(* Type elaboration and expression checking. No contract-specific recognizers. *)
open Uplc_c_ast
module I = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic
module SC = Cabol_kernel.Script_context
module M = Map.Make (String)
exception Fail of D.t
let fail_code_ex ?help ?related code at message =
  raise (Fail (D.error ~code ~message ~primary:at ?help ?related ~origin:D.Typing ~language_id:"uplc_c" ()))
let fail_code code at message = fail_code_ex code at message
let fail at message = fail_code "UPLC-E3001" at message
let suggest = Cabol_backend.Diagnostic_suggest.format_unknown
let builtin_arities =
  [ ("plutus_starts_at_or_after",2);("plutus_ends_before",2);("plutus_starts_after",2);
    ("plutus_ends_at_or_before",2);("plutus_signed_by",2);("plutus_own_script_hash",1);
    ("plutus_own_policy_id",1);("plutus_own_output_ref",1);("plutus_script_subject",1);
    ("plutus_script_info",1);("plutus_cert_index",1);("plutus_proposal_index",1);
    ("plutus_certificate",1);("plutus_proposal",1);("plutus_voter",1);
    ("plutus_reward_credential",1);("plutus_pays_pkh",2);("plutus_pays_script",2);
    ("plutus_output_lovelace",1);("plutus_inline_datum",1);("plutus_has_inline_datum",1);
    ("plutus_output_asset",3);("plutus_mint_quantity",3);("plutus_constr_tag",1);
    ("plutus_constr_fields",1);("plutus_integer",1);("plutus_bytes",1);("plutus_list",1);
    ("plutus_serialise_data",1);("plutus_sha2_256",1);("plutus_sha3_256",1);
    ("plutus_blake2b_256",1);("plutus_append_string",2);("plutus_decode_utf8",1);
    ("plutus_encode_utf8",1);("plutus_rotate_bytes",2);("plutus_verify_ed25519",3);
    ("bytes",1) ]
type typ =
  | Int | UInt of int | Bool | Bytes of int option | Str | Data | Unit
  | Record of string * int * (string * typ) list
  | Variant of string * string * string * arm list
  | List of typ | Map of typ * typ | Pair of typ * typ | View of typ | Const of typ
  | Context | Tx | Output | Input | Mint
and arm = { tag : int; name : string; fields : (string * typ) list }
type value = { ty : typ; ir : I.expr }
type binding = { ty : typ; current : I.expr option; writable : bool; used : bool ref }
type signature = { params : (string * typ) list; result : typ; ir_name : string }
type ctx = {
  types : (string * Uplc_c_ast.ty) list;
  enums : (string * (string * Z.t) list) list;
  mutable serial : int;
  mutable functions : signature M.t;
  (* Wave P1: user function currently being checked (recursion
      refusal by user name) and the validator purpose (datum gate). *)
  mutable current_fn : string option;
  mutable purpose : SC.purpose option;
}
type env = {
  vars : binding M.t;
  indexes : (string * string * value) list;
  arms : (string * string * (string * value) list) list;
}
let empty_env = { vars=M.empty; indexes=[]; arms=[] }
let fresh c label = c.serial <- c.serial + 1; Printf.sprintf "upc_%s_%d" label c.serial
let rec base = function View t | Const t -> base t | t -> t
let rec ir_ty = function
  | Int | UInt _ -> I.TInt | Bool -> I.TBool | Unit -> I.TUnit
  | Bytes (Some 28) -> I.THash28 | Bytes (Some 32) -> I.THash32
  | Bytes _ | Str -> I.TBytes
  | Data | Context | Tx | Output | Input -> I.TOpaqueData
  | Mint -> I.TRecord {name="MintEntry";constr_tag=0;arity=I.Exact_arity;fields=["policy",I.TBytes;"token",I.TBytes;"quantity",I.TInt]}
  | View t | Const t -> ir_ty t
  | List t -> I.TList (ir_ty t)
  | Map (k,v) -> I.TMap {key=ir_ty k;value=ir_ty v}
  | Pair(k,v) -> I.TTuple [ir_ty k;ir_ty v]
  | Record (name,constr_tag,fields) -> I.TRecord {name;constr_tag;arity=I.Exact_arity;fields=List.map (fun (n,t)->n,ir_ty t) fields}
  | Variant (name,_,_,arms) -> I.TVariant {name;arms=List.map (fun a -> {I.arm_tag=a.tag;arm_name=a.name;arm_fields=List.map (fun (n,t)->n,ir_ty t) a.fields}) arms}
let rec string_of_ty = function
  | Int -> "int" | UInt w -> "uint" ^ string_of_int w | Bool -> "bool"
  | Bytes None -> "bytes" | Bytes (Some n) -> "bytes" ^ string_of_int n
  | Str -> "str" | Data -> "data" | Unit -> "void"
  | Record (n, _, _) -> n | Variant (n, _, _, _) -> n
  | List t -> "list<" ^ string_of_ty t ^ ">"
  | Map (k, v) -> "map<" ^ string_of_ty k ^ "," ^ string_of_ty v ^ ">"
  | Pair (k, v) -> "pair<" ^ string_of_ty k ^ "," ^ string_of_ty v ^ ">"
  | View t -> string_of_ty t ^ " view" | Const t -> string_of_ty t
  | Context -> "ScriptContext" | Tx -> "TxInfo" | Output -> "TxOut"
  | Input -> "TxInInfo" | Mint -> "MintEntry"
let same a b = match base a,base b with
  | UInt n, UInt m -> n=m
  | a,b -> a=b
let integer t = match base t with Int | UInt _ -> true | _ -> false
let bytes t = match base t with Bytes _ -> true | _ -> false
let int n at = I.EInt (Z.of_int n,at)
let value ty ir = {ty;ir}
let rec resolve c at ?(seen=[]) = function
  | Uplc_c_ast.Const t -> Const(resolve c at ~seen t)
  | Named n ->
      (match n with
      | "plutus_int_t" | "int" | "int64_t" | "int32_t" | "size_t" -> Int
      | "uint8_t" -> UInt 8 | "uint32_t" -> UInt 32 | "uint64_t" -> UInt 64
      | "bool" | "_Bool" -> Bool | "void" -> Unit
      | "bytes_t" -> Bytes None
      | "pkh_t" | "policy_id_t" | "bytes28_t" -> Bytes (Some 28)
      | "tx_id_t" | "bytes32_t" -> Bytes (Some 32)
      | "str_t" -> Str | "data_t" -> Data
      | "ScriptContext" -> Context | "TxInfo" -> Tx | "TxOut" -> Output | "TxInInfo" -> Input
      | "float" | "double" -> fail_code "UPLC-E3018" at "floating-point types are unavailable on cardano-uplc-v3"
      | _ when List.mem_assoc n c.enums -> Int
      | _ -> if List.mem n seen then fail at ("recursive data type: "^n);
          match List.assoc_opt n c.types with
          | None ->
              let known = List.map fst c.types @ List.map fst c.enums
                @ ["int";"bool";"bytes_t";"pkh_t";"policy_id_t";"tx_id_t";
                   "str_t";"data_t";"ScriptContext";"TxInfo";"TxOut";"TxInInfo"] in
              let msg, help = suggest ~kind:"type" ~name:n known in
              fail_code_ex "UPLC-E3001" at msg ?help
          | Some (Named _ as t) -> resolve c at ~seen:(n::seen) t
          | Some t ->
              (match resolve c at ~seen:(n::seen) t with
              | Record (_,tag,fs) -> Record(n,tag,fs)
              | Variant (_,tf,uf,arms) -> Variant(n,tf,uf,arms)
              | t -> t))
  | Pointer (true,t) ->
      let t=resolve c at ~seen t in
      (match t with Record _ | Variant _ | Context | Output | Input -> View t
       | _ -> fail_code "UPLC-E3012" at "const pointers are borrowed struct views only")
  | Pointer (false,_) -> fail_code "UPLC-E3012" at "mutable raw pointers are unavailable on-chain; use const struct view parameters"
  | Uplc_c_ast.List t -> List (resolve c at ~seen t)
  | Uplc_c_ast.Map (k,v) -> Map (resolve c at ~seen k,resolve c at ~seen v)
  | Uplc_c_ast.Union _ -> fail at "a union must belong to a struct with an enum tag"
  | Uplc_c_ast.Record (tag,fs) ->
      let unions=List.filter_map (function (n,Uplc_c_ast.Union xs)->Some(n,xs)|_->None) fs in
      (match unions with
       | [] -> Record("anonymous",tag,List.map(fun(n,t)->n,resolve c at ~seen t) fs)
       | [(un,us)] ->
           let tags=List.filter_map(function(n,Named en) when List.mem_assoc en c.enums -> Some(n,List.assoc en c.enums)|_->None) fs in
           (match tags with
            | [(tn,es)] when List.length fs=2 && List.length us<=List.length es ->
                let arms=List.mapi(fun i (en,z)->
                  let name,fields=if i>=List.length us then en,[] else
                    let n,t=List.nth us i in
                    match resolve c at ~seen t with
                    | Record(_,_,fields)->n,fields
                    | t->n,[("value",t)] in
                  if not (Z.fits_int z) || Z.sign z<0 then fail at "constructor tags must be nonnegative machine integers";
                  {tag=Z.to_int z;name;fields}) es in
                Variant("anonymous",tn,un,arms)
            | _ -> fail at "a tagged union requires exactly one enum tag and one union; arms follow enum declaration order")
       | _ -> fail at "a tagged struct must have exactly one union")
let lookup env at n = match M.find_opt n env.vars with Some b->b
  |None->
      let msg, help = suggest ~kind:"identifier" ~name:n (List.map fst (M.bindings env.vars)) in
      fail_code_ex "UPLC-E3001" at msg ?help
let read env at n = let b=lookup env at n in b.used := true; match b.current with Some ir->value b.ty ir |None->fail at ("read of uninitialized variable '"^n^"'")
let bind env n ty ir writable = {env with vars=M.add n {ty;current=Some ir;writable;used=ref false} env.vars}
let rec default at = function
  | View t | Const t -> default at t
  | Bool -> I.EBool(false,at) | Int | UInt _ -> int 0 at | Unit -> I.EUnit at
  | Bytes (Some n) -> I.EBytes(Bytes.make n '\000',at)
  | Bytes None | Str -> I.EBytes(Bytes.empty,at)
  | List t -> I.EListNil(ir_ty t,at)
  | Map (k,v) -> I.EUnop(I.DecodeData(ir_ty(Map(k,v))),I.EUnop(I.MapData,I.EListNil(I.TTuple[I.TOpaqueData;I.TOpaqueData],at),at),at)
  | Record(_,_,fs) as t -> I.EMakeRecord(ir_ty t,List.map(fun(_,t)->default at t) fs,at)
  | Variant(_,_,_,a::_) as t -> I.EMakeVariant(ir_ty t,a.tag,List.map(fun(_,t)->default at t)a.fields,at)
  | _ -> I.EUnop(I.IData,int 0 at,at)
let width_guard c at width e =
  let n=fresh c "unsigned" in let v=I.EVar(n,at) in
  I.ELet(n,I.TInt,e,I.EIf(I.EBinop(I.And,I.EBinop(I.Gte,v,int 0 at,at),I.EBinop(I.Lt,v,I.EInt(Z.shift_left Z.one width,at),at),at),v,I.EReject(I.TInt,"unsigned value outside declared width",at),at),at)
let wrap_uint at width e = I.EBinop(I.Mod,e,I.EInt(Z.shift_left Z.one width,at),at)
(* W4B 2a: C99 6.3.1.1 integer promotions + 6.3.1.8 usual arithmetic
   conversions over {int, uint8, uint32, uint64}: uint8 promotes to
   int; uint32/uint64 keep their unsigned type and an int operand
   converts into it. Narrowing to a declared width happens only on
   assignment/cast ([coerce]), never in promoted arithmetic. *)
let promote_ty t = match base t with UInt w when w < 32 -> Int | _ -> t
let common_int_ty a b =
  match promote_ty a, promote_ty b with
  | UInt w, Int | Int, UInt w -> UInt w
  | UInt w, UInt x -> UInt (max w x)
  | _ -> Int
let int_operand at target (v : value) =
  match base target, base v.ty with
  | UInt w, Int -> value target (wrap_uint at w v.ir)
  | _ -> value target v.ir
let int_pair at (a : value) (b : value) =
  let t = common_int_ty a.ty b.ty in
  (t, int_operand at t a, int_operand at t b)
let coerce _c at dest (v:value) =
  if same dest v.ty then v.ir else
  match base dest,base v.ty with
  | UInt w,(Int|UInt _) -> wrap_uint at w v.ir
  | Int,UInt _ -> v.ir
  | Str,Bytes _ -> v.ir
  | Bool,(Int|UInt _) -> I.EBinop(I.Neq,v.ir,int 0 at,at)
  | Int,Bool -> I.EIf(v.ir,int 1 at,int 0 at,at)
  | Bytes _,(Bytes _|Str) ->
      (match dest,v.ir with Bytes(Some n),I.EBytes(b,_) when Bytes.length b<>n -> fail at "byte literal has the wrong fixed width"|_->());
      (match base dest with Bytes(Some _) ->
        I.EUnop(I.DecodeData(ir_ty dest),I.EUnop(I.BData,v.ir,at),at)
       |_->v.ir)
  | Data,t when I.is_data_ty(ir_ty t) -> I.EUnop(I.EncodeData(ir_ty t),v.ir,at)
  | _ ->
      fail_code_ex "UPLC-E3001" at
        (Printf.sprintf "expected %s, found %s: incompatible types"
           (string_of_ty dest) (string_of_ty v.ty))
        ~help:(Printf.sprintf "expected %s, found %s; add an explicit conversion"
                 (string_of_ty dest) (string_of_ty v.ty))
let bool c at v = coerce c at Bool v
(* Guard and induction-variable identities use SSA binders, not source names.
   Shadowing or assignment therefore cannot reuse an old tag/index proof. *)
let ffi_intrinsics = ["ffiAlloc";"ffiStore32";"ffiLoad32";"ffiFree";
  "ffiRead";"ffiWrite";"ffiLoadU8";"ffiLoadI8";"ffiLoad16";"ffiStore16";
  "ffiStore8";"ffiLoad64";"ffiStore64"]
let rec path env (e:expr) = match e.node with
  | Name n ->
      let rec identity = function
        | I.EVar(v,_) -> v
        | I.EProject(v,i,_) -> identity v ^ ".field" ^ string_of_int i
        | I.EInt(z,_) -> "integer:" ^ Z.to_string z
        | _ -> "constant:" ^ n in
      (match M.find_opt n env.vars with Some {current=Some v;_}->identity v |_->n)
  | Member(x,n)->path env x^"."^n
  | Index(x,i)->path env x^"["^path env i^"]" | Int n -> Z.to_string n
  | _ -> ""
let rec expr c env (e:expr) : value =
  let at=e.at in
  match e.node with
  | Int n -> value Int (I.EInt(n,at))
  | FloatLit _ -> fail_code "UPLC-E3018" at "floating-point literals are unavailable on cardano-uplc-v3"
  | Bool b -> value Bool (I.EBool(b,at))
  | String s -> value Str (I.EBytes(Bytes.of_string s,at))
  | Name n -> read env at n
  | Init _ -> fail at "an initialize list needs a declared aggregate type"
  | Cast(t,x) ->
      let t=resolve c at t in
      (match x.node with
       | Init _ -> value t (initialize c env at t x)
       | _ -> let v=expr c env x in
         match base v.ty,t with
         | Data,t when t<>Data -> value t (I.EUnop(I.DecodeData(ir_ty t),v.ir,at))
         | _ -> value t (coerce c at t v))
  | Member({node=Member(root,un);_},an) ->
      (match List.find_opt(fun(r,a,_)->r=path env root && a=an) env.arms with
       | Some(_,_,fields) ->
           (match base (expr c env root).ty with Variant(_,_,union_name,_) when union_name=un -> () | _ -> fail at "unknown union field");
           let t=Record("arm",0,List.map(fun(n,(v:value))->n,v.ty)fields) in
           value t (I.EMakeRecord(ir_ty t,List.map(fun(_,v)->v.ir)fields,at))
       | None -> member c env e (expr c env {node=Member(root,un);at}) an)
  | Member(x,n) -> member c env e (expr c env x) n
  | Index(xs,i) ->
      (match List.find_opt(fun(a,n,_)->a=path env xs && n=path env i) env.indexes with
       | Some(_,_,v)->v
       | None ->
          let xs=expr c env xs and i=expr c env i in
          (match base xs.ty with
           | List t ->
               if not(integer i.ty) then fail at "list index must be integral";
               let n=fresh c "item" in
               value t (I.EMatchVariant(I.EListAt(xs.ir,i.ir,at),[
                 {I.arm_tag=0;binders=[n,ir_ty t];arm_body=I.EVar(n,at)};
                 {I.arm_tag=1;binders=[];arm_body=I.EReject(ir_ty t,"list index out of bounds",at)}],at))
           | Bytes _ -> value Int (I.EBinop(I.IndexByte,xs.ir,i.ir,at))
           | View _ -> fail_code "UPLC-E3012" at "pointer arithmetic is unavailable on borrowed views"
           | _ -> fail at "subscript requires a list or bytes"))
  | Unary(("&"|"*"),_) -> fail_code "UPLC-E3012" at "address-of and raw dereference are unavailable on-chain"
  | Unary(op,x) ->
      let v=expr c env x in
      (match op with
       | "!" -> value Bool (I.EUnop(I.Not,bool c at v,at))
       | "+" when integer v.ty -> value (promote_ty v.ty) v.ir
       | "-" when integer v.ty ->
           (match base v.ty with
            | UInt w when w < 32 -> value Int (I.EUnop(I.Neg,v.ir,at))
            | UInt w -> value v.ty (wrap_uint at w (I.EUnop(I.Neg,v.ir,at)))
            | _ -> value v.ty (I.EUnop(I.Neg,v.ir,at)))
       | "~" ->
           (match base v.ty with
            | Bytes _ -> value v.ty (I.EUnop(I.ComplementBytes,v.ir,at))
            | UInt w when w < 32 -> value Int (I.EBinop(I.Sub,int (-1) at,v.ir,at))
            | UInt w -> value v.ty (I.EBinop(I.Sub,I.EInt(Z.pred(Z.shift_left Z.one w),at),v.ir,at))
            | _ -> fail_code "UPLC-E3019" at "bitwise integer operators require an explicit unsigned fixed-width type")
       | "&" | "*" -> fail_code "UPLC-E3012" at "address-of and raw dereference are unavailable on-chain"
       | _ -> fail at ("unsupported unary operator "^op))
  | Binary(op,a,b) -> binary c env at op a b
  | Conditional(test,a,b) ->
      let test=expr c env test and a=expr c env a and b=expr c env b in
      if integer a.ty && integer b.ty then
        let (t,x,y)=int_pair at a b in
        value t (I.EIf(bool c at test,x.ir,y.ir,at))
      else value a.ty (I.EIf(bool c at test,a.ir,coerce c at a.ty b,at))
  | Call(n,args) -> call c env at n args
and member c _env (e:expr) (v:value) n =
  let at=e.at in
  match base v.ty,n with
  | Context,"tx" -> value Tx v.ir
  | Context,"own_policy_id" -> value (Bytes(Some 28)) (I.EUnop(I.UnBData,I.EScriptSubject at,at))
  | Context,"redeemer" -> value Data (I.ERedeemer(I.TOpaqueData,at))
  | Context,"datum" ->
      (match c.purpose with
       | Some SC.Spending -> ()
       | Some purp ->
           fail_code_ex "UPLC-E-PURPOSE" at
             (Printf.sprintf "datum access requires a spending validator, found %s purpose"
                (Cabol_kernel.Script_context.purpose_to_string purp))
             ~help:"move the datum access into a [[plutus::validator(spending)]] function, or use tx.datums / inline datum accessors"
       | None -> ());
      value Data (I.EDatum(I.TOpaqueData,at))
  | Context,"script_info" -> value Data (I.EScriptInfo at)
  | Tx,"signatories" -> value (List(Bytes None)) (I.ETxSignatories at)
  | Tx,"outputs" -> value (List Output) (I.ETxOutputs at)
  | Tx,"inputs" -> value (List Input) (I.ETxInputs at)
  | Tx,"reference_inputs" -> value (List Input) (I.ETxRefInputs at)
  | Tx,"fee" -> value Int (I.ETxFee at)
  | Tx,("id"|"tx_id") -> value (Bytes(Some 32)) (I.ETxId at)
  | Tx,"certificates" -> value (List Data) (I.ETxCerts at)
  | Tx,"proposals" -> value (List Data) (I.ETxProposals at)
  | Tx,"datums" -> value (Map(Bytes(Some 32),Data)) (I.ETxDatums at)
  | Tx,"redeemers" -> value (Map(Data,Data)) (I.ETxRedeemers at)
  | Tx,"withdrawals" -> value (Map(Data,Int)) (I.ETxWithdrawals at)
  | Tx,"votes" -> value (Map(Data,Data)) (I.ETxVotes at)
  | Tx,"mint" ->
      let elem=fresh c "mint" and acc=fresh c "mints" and idx=fresh c "idx" in
      value (List Mint) (I.EListRev(I.EFold({fold_coll=I.TxMintFlattened;fold_acc_ty=I.TList(ir_ty Mint);fold_acc_init=I.EListNil(ir_ty Mint,at);fold_acc=acc;fold_elem=elem;fold_index=idx;fold_pred=None;fold_body=I.EListCons(I.EUnop(I.DecodeData(ir_ty Mint),I.EVar(elem,at),at),I.EVar(acc,at),at)},at),at))
  | List _,"items" -> v
  | List _,"len" -> value Int (I.EListLen(v.ir,at))
  | Bytes _,"len" -> value Int (I.EUnop(I.ByteLength,v.ir,at))
  | Map(k,t),"items" -> value (List(Pair(k,t))) (I.EMapEntries(v.ir,at))
  | Map _,"len" -> value Int (I.EListLen(I.EMapEntries(v.ir,at),at))
  | Pair(k,_),"key" -> value k (I.EProject(v.ir,0,at))
  | Pair(_,t),"value" -> value t (I.EProject(v.ir,1,at))
  | Output,"lovelace" -> value Int (I.ETxOutProj(I.OutLovelace,v.ir,at))
  | Output,("payment_pkh"|"address_pkh") -> value (Bytes(Some 28)) (I.ETxOutProj(I.OutPaymentPkh,v.ir,at))
  | Output,"script_hash" -> value (Bytes(Some 28)) (I.ETxOutProj(I.OutScriptHash,v.ir,at))
  | Output,"inline_datum" -> value Data (I.ETxOutProj(I.OutInlineDatum,v.ir,at))
  | Output,"value" -> value (Map(Bytes None,Map(Bytes None,Int))) (I.ETxOutProj(I.OutValueData,v.ir,at))
  | Input,("resolved"|"output") -> value Output (I.ETxInProj(I.InOutput,v.ir,at))
  | Input,"tx_id" -> value (Bytes(Some 32)) (I.ETxInProj(I.InOutRefTxId,v.ir,at))
  | Input,"output_index" -> value Int (I.ETxInProj(I.InOutRefIdx,v.ir,at))
  | Input,"out_ref" -> value Data (I.ETxInProj(I.InOutRef,v.ir,at))
  | Mint,("policy"|"policy_id") -> value (Bytes None) (I.EProject(v.ir,0,at))
  | Mint,("token"|"asset_name") -> value (Bytes None) (I.EProject(v.ir,1,at))
  | Mint,("quantity"|"qty") -> value Int (I.EProject(v.ir,2,at))
  | Record(_,_,fs),_ ->
      (match List.find_index(fun(k,_)->k=n)fs with
       | None->
           let msg, help = suggest ~kind:"record field" ~name:n (List.map fst fs) in
           fail_code_ex "UPLC-E3001" at msg ?help
       | Some i -> let t=snd(List.nth fs i) in let ir=I.EProject(v.ir,i,at) in
           value t (match t with UInt w->width_guard c at w ir|_->ir))
  | Variant(_,tf,_,_),n when n=tf -> value Int (I.EUnop(I.UnConstrTag,I.EUnop(I.EncodeData(ir_ty v.ty),v.ir,at),at))
  | Variant _,_ -> fail_code "UPLC-E3021" at "union access requires the corresponding tag-checked switch case"
  | _ -> fail at ("no field '"^n^"' on this type")
and binary c env at op a b =
  let a=expr c env a and b=expr c env b in
  let bin op t x y = value t (I.EBinop(op,x,y,at)) in
  if (match a.ty,b.ty with View _,_|_,View _->true|_->false) then fail_code "UPLC-E3012" at "borrowed views do not support pointer arithmetic or comparison";
  match op with
  | "&&" -> value Bool (I.EIf(bool c at a,bool c at b,I.EBool(false,at),at))
  | "||" -> value Bool (I.EIf(bool c at a,I.EBool(true,at),bool c at b,at))
  | ("==" | "!=") when base a.ty=Str && base b.ty=Str ->
      let same=I.EBinop(I.EqualsString,I.EUnop(I.DecodeUtf8,a.ir,at),I.EUnop(I.DecodeUtf8,b.ir,at),at) in
      value Bool (if op="==" then same else I.EUnop(I.Not,same,at))
  | "==" | "!=" ->
      let (a,b) =
        if integer a.ty && integer b.ty then
          let (_t,x,y)=int_pair at a b in (x,y)
        else (a, value a.ty (coerce c at a.ty b)) in
      bin (if op="==" then I.Eq else I.Neq) Bool a.ir b.ir
  | "<" | "<=" | ">" | ">=" ->
      if not(integer a.ty && integer b.ty) then fail at "ordered comparison requires integers";
      let (_t,x,y)=int_pair at a b in
      bin (match op with "<"->I.Lt|"<="->I.Lte|">"->I.Gt|_->I.Gte) Bool x.ir y.ir
  | "&" | "|" | "^" | "<<" | ">>" ->
      let bop=match op with "&"->I.BitAnd|"|"->I.BitOr|"^"->I.BitXor|_->I.ShiftBytes in
      let shift=op="<<" || op=">>" in
      if bytes a.ty && (if shift then integer b.ty else bytes b.ty) then
        bin bop (Bytes None) a.ir (if op=">>" then I.EUnop(I.Neg,b.ir,at) else b.ir)
      else (match base a.ty,base b.ty with
       | UInt w,(UInt _|Int) when shift || (match base b.ty with UInt _->true|_->false) ->
           let w=if shift then (if w<32 then 32 else w) else (match common_int_ty a.ty b.ty with UInt w2->w2|Int->32|_->w) in
           let rty=if shift then (match base a.ty with UInt x when x<32->Int|_->UInt w) else common_int_ty a.ty b.ty in
           let to_bs v=I.ETernop(I.IntegerToByteString,I.EBool(true,at),int (w/8) at,wrap_uint at w v,at) in
           let x=to_bs a.ir in let y=if shift then (if op=">>" then I.EUnop(I.Neg,b.ir,at) else b.ir) else to_bs b.ir in
           let ir=I.EBinop(I.ByteStringToInteger,I.EBool(true,at),I.EBinop(bop,x,y,at),at) in
           let ir=if shift then I.EIf(I.EBinop(I.And,I.EBinop(I.Gte,b.ir,int 0 at,at),I.EBinop(I.Lt,b.ir,int w at,at),at),ir,I.EReject(I.TInt,"shift count outside unsigned width",at),at) else ir in
           value rty ir
       | _ -> fail_code "UPLC-E3019" at "bitwise operators require bytes or explicit unsigned fixed-width integers")
  | "+" | "-" | "*" | "/" | "%" ->
      if not(integer a.ty && integer b.ty) then fail at "arithmetic requires integer operands";
      let (t,x,y)=int_pair at a b in
      let ir=I.EBinop((match op with "+"->I.Add|"-"->I.Sub|"*"->I.Mul|"/"->I.Quot|_->I.Rem),x.ir,y.ir,at) in
      value t (match t with UInt w->wrap_uint at w ir|_->ir)
  | _ -> fail at ("unsupported binary operator '"^op^"'")
and call c env at n args =
  (* Wave P1: recursion refused by user function name, never by
     internal SSA name. *)
  (match c.current_fn with
   | Some cur when cur = n ->
       fail_code_ex "UPLC-E-RECURSE" at
         (Printf.sprintf "recursive call to '%s' is refused: uplC functions must be acyclic" n)
         ~help:(Printf.sprintf "inline or restructure '%s' so it does not call itself; use a bounded loop or fold instead" n)
   | _ -> ());
  if M.mem n env.vars then fail at ("local value is not callable: "^n);
  if List.mem n ["malloc";"calloc";"realloc";"free";"alloca"] then fail_code "UPLC-E3012" at "heap allocation and raw pointers are unavailable on-chain";
  let vs=List.map(expr c env)args in
  let unary op t v=value t (I.EUnop(op,v.ir,at)) in
  let expect_ctx (v:value)=if base v.ty<>Context then fail at "first argument must be a ScriptContext view" in
  let out (v:value)=if not(List.mem (base v.ty) [Data;Output]) then fail at "expected TxOut Data" in
  match n,vs with
  | "plutus_starts_at_or_after",[ctx;ts] | "plutus_ends_before",[ctx;ts]
  | "plutus_starts_after",[ctx;ts] | "plutus_ends_at_or_before",[ctx;ts] ->
      expect_ctx ctx; if not(integer ts.ty) then fail at "time fence requires an integer timestamp";
      value Bool (I.EFence((match n with "plutus_starts_at_or_after"->I.StartsAtOrAfter|"plutus_starts_after"->I.StartsAfter|"plutus_ends_at_or_before"->I.EndsAtOrBefore|_->I.EndsBefore),ts.ir,at))
  | "plutus_signed_by",[ctx;p] -> expect_ctx ctx; if not(bytes p.ty) then fail at "signer must be bytes";
      let elem_ir=match ir_ty p.ty with
        | I.THash28|I.THash32|I.TAssetName -> I.EUnop(I.UnBData,I.EUnop(I.BData,p.ir,at),at)
        | _ -> p.ir in
      value Bool (I.EListMem(elem_ir,I.ETxSignatories at,at))
  | "plutus_own_script_hash",[ctx] -> expect_ctx ctx; value (Bytes(Some 28)) (I.EOwnScriptHash at)
  | "plutus_own_policy_id",[ctx] -> expect_ctx ctx; value (Bytes(Some 28)) (I.EUnop(I.UnBData,I.EScriptSubject at,at))
  | "plutus_own_output_ref",[ctx] -> expect_ctx ctx; value Data (I.EOwnTxOutRef at)
  | "plutus_script_subject",[ctx] -> expect_ctx ctx; value Data (I.EScriptSubject at)
  | "plutus_script_info",[ctx] -> expect_ctx ctx; value Data (I.EScriptInfo at)
  | "plutus_cert_index",[ctx] -> expect_ctx ctx; value Int (I.EScriptInfoArg(I.SICertIndex,at))
  | "plutus_proposal_index",[ctx] -> expect_ctx ctx; value Int (I.EScriptInfoArg(I.SIProposalIndex,at))
  | "plutus_certificate",[ctx] -> expect_ctx ctx; value Data (I.EScriptInfoArg(I.SICert,at))
  | "plutus_proposal",[ctx] -> expect_ctx ctx; value Data (I.EScriptInfoArg(I.SIProposal,at))
  | "plutus_voter",[ctx] -> expect_ctx ctx; value Data (I.EScriptInfoArg(I.SIVoter,at))
  | "plutus_reward_credential",[ctx] -> expect_ctx ctx; value Data (I.EScriptInfoArg(I.SIRewardCred,at))
  | "plutus_pays_pkh",[o;p] -> out o; value Bool (I.ETxOutProj(I.OutPaysPkh p.ir,o.ir,at))
  | "plutus_pays_script",[o;p] -> out o; value Bool (I.ETxOutProj(I.OutPaysScript p.ir,o.ir,at))
  | "plutus_output_lovelace",[o] -> out o; value Int (I.ETxOutProj(I.OutLovelace,o.ir,at))
  | "plutus_inline_datum",[o] -> out o; value Data (I.ETxOutProj(I.OutInlineDatum,o.ir,at))
  | "plutus_has_inline_datum",[o] -> out o; value Bool (I.ETxOutProj(I.OutHasInlineDatum,o.ir,at))
  | "plutus_output_asset",[o;p;t] -> out o; value Int (I.ETxOutProj(I.OutAsset{policy=p.ir;token=t.ir},o.ir,at))
  | "plutus_mint_quantity",[ctx;p;t] -> expect_ctx ctx; value Int (I.EMintQty(p.ir,t.ir,at))
  | "plutus_constr_tag",[d] -> unary I.UnConstrTag Int d
  | "plutus_constr_fields",[d] -> unary I.UnConstrFields (List Data) d
  | "plutus_integer",[d] -> unary I.UnIData Int d
  | "plutus_bytes",[d] -> unary I.UnBData (Bytes None) d
  | "plutus_list",[d] -> unary I.UnListData (List Data) d
  | "plutus_serialise_data",[d] -> unary I.SerialiseData (Bytes None) d
  | ("plutus_sha2_256"|"plutus_sha3_256"|"plutus_blake2b_256"),[d] ->
      unary (match n with "plutus_sha2_256"->I.Sha2_256|"plutus_sha3_256"->I.Sha3_256|_->I.Blake2b_256) (Bytes(Some 32)) d
  | "plutus_append_string",[{ty=Str;ir=a};{ty=Str;ir=b}] ->
      value Str (I.EUnop(I.EncodeUtf8,I.EBinop(I.AppendString,I.EUnop(I.DecodeUtf8,a,at),I.EUnop(I.DecodeUtf8,b,at),at),at))
  | "plutus_decode_utf8",[v] when bytes v.ty ->
      value Str (I.EUnop(I.EncodeUtf8,I.EUnop(I.DecodeUtf8,v.ir,at),at))
  | "plutus_encode_utf8",[{ty=Str;ir}] ->
      value (Bytes None) (I.EUnop(I.EncodeUtf8,I.EUnop(I.DecodeUtf8,ir,at),at))
  | "plutus_rotate_bytes",[d;k] -> value (Bytes None) (I.EBinop(I.RotateBytes,d.ir,k.ir,at))
  | "plutus_verify_ed25519",[k;m;s] -> value Bool (I.ETernop(I.VerifyEd25519,k.ir,m.ir,s.ir,at))
  | "bytes",[{ty=Str;ir=I.EBytes(b,_)}] ->
      let s=Bytes.to_string b in let len=String.length s in
      if len mod 2<>0 then fail at "bytes() requires an even-length hexadecimal string";
      let digit ch=match ch with '0'..'9'->Char.code ch-48|'a'..'f'->Char.code ch-87|'A'..'F'->Char.code ch-55|_->fail at "invalid hexadecimal byte literal" in
      let b=Bytes.init(len/2)(fun i->Char.chr(digit s.[i*2]*16+digit s.[i*2+1])) in
      value (Bytes None) (I.EBytes(b,at))
  | _ ->
      match M.find_opt n c.functions with
      | None when List.mem n ffi_intrinsics ->
          fail_code "FFI-E4001" at ("uplcrane memory intrinsic '"^n^"' is forbidden on cardano-uplc-v3; use --target uplcrane-v1")
      | None ->
          (match List.assoc_opt n builtin_arities with
           | Some want ->
               fail_code_ex "UPLC-E-ARITY" at
                 (Printf.sprintf "wrong number of arguments for builtin '%s': expected %d, found %d"
                    n want (List.length args))
                 ~help:(Printf.sprintf "builtin '%s' takes exactly %d argument(s)" n want)
           | None ->
               let known = List.map fst (M.bindings c.functions) @ List.map fst builtin_arities in
               let msg, help = suggest ~kind:"function" ~name:n known in
               fail_code_ex "UPLC-E3001" at msg ?help)
      | Some f ->
          if List.length vs<>List.length f.params then
            fail_code_ex "UPLC-E-ARITY" at
              (Printf.sprintf "wrong number of arguments for '%s': expected %d, found %d"
                 n (List.length f.params) (List.length vs))
              ~help:(Printf.sprintf "function '%s' takes %d argument(s)" n (List.length f.params));
          value f.result (I.ECall(f.ir_name,List.map2(fun(_,t)v->coerce c at t v)f.params vs,at))
and initialize c env at t (e:expr) = match base t,e.node with
  | Record(_,_,fs),Init xs ->
      let positional=ref 0 in
      let supplied=List.map(fun(name,e)->let name=match name with Some n->n|None->if !positional>=List.length fs then fail at "too many initialize values"; let n=fst(List.nth fs !positional) in incr positional;n in name,e)xs in
      if List.length(List.sort_uniq String.compare(List.map fst supplied))<>List.length supplied then fail at "duplicate designated initialize";
      List.iter(fun(n,_)->if not(List.mem_assoc n fs)then fail at ("unknown initialize field "^n))supplied;
      I.EMakeRecord(ir_ty t,List.map(fun(n,t)->match List.assoc_opt n supplied with None->default at t|Some e->initialize c env e.at t e)fs,at)
  | _ -> coerce c at t (expr c env e)
