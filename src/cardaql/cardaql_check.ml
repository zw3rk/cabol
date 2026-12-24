(** SQL elaboration. Queries are structural folds over ledger collections;
    joins are admitted only when their cardinality is bounded by a singleton
    or by the assets of the current UTXO. *)
open Cardaql_ast
module IR = Cabol_backend.Cardano_ir
module S = Cardaql_schema
module SC = Cabol_kernel.Script_context

type env = {
  types : (string * IR.ty) list;
  vars : (string * S.value) list;
  rows : (string * S.row) list;
  outer_rows : (string * S.row) list list;
  ctes : (string * query) list;
  expanding : (string * span) list;
  guards : string list;
  purpose : SC.purpose;
  fresh : string -> string;
  aggregate_query : query option;
  negating : bool;
  in_scan : bool;
}
let refuse ?help code sp msg = raise (Refuse (code, sp, msg, help))
let fail ?help sp msg = refuse ?help "CQL-E3003" sp msg
let suggest = Cabol_backend.Diagnostic_suggest.format_unknown
(* Wave P1: readable IR type names for expected/found messages. *)
let rec string_of_ty = function
  | IR.TUnit -> "unit" | IR.TBool -> "bool" | IR.TInt -> "int"
  | IR.TBytes -> "bytes" | IR.THash28 -> "hash28" | IR.THash32 -> "hash32"
  | IR.TAssetName -> "asset_name" | IR.TPosixTime -> "posix_time"
  | IR.TOption o -> "option<" ^ string_of_ty o.elem ^ ">"
  | IR.TList t -> "list<" ^ string_of_ty t ^ ">"
  | IR.TMap m -> "map<" ^ string_of_ty m.key ^ "," ^ string_of_ty m.value ^ ">"
  | IR.TTuple ts -> "(" ^ String.concat ", " (List.map string_of_ty ts) ^ ")"
  | IR.TRecord r -> r.name | IR.TVariant v -> v.name
  | IR.TOpaqueData -> "data" | IR.TBlsG1 -> "bls_g1" | IR.TBlsG2 -> "bls_g2"
  | IR.TBlsMlResult -> "bls_ml_result"
let scalar = S.scalar
let int = S.int
let bin = S.bin
let truth sp = IR.EBool (true, sp)
let falsehood sp = IR.EBool (false, sp)
let present sp (x:S.value) = Option.value x.present ~default:(truth sp)
let both sp a b = bin sp IR.And a b
let require_present sp (x:S.value) = match x.present with
  | None -> x.value
  | Some _ -> fail sp "nullable value requires COALESCE or an explicit null predicate"
let nonnull x = {x with S.present=None}
(* Asset-join fusion helpers. The auction/escrow patterns pin one
   (policy, token) pair of a UTXO's Value map; those map entries are
   unique per (policy, token), so a direct [OutAsset] lookup can
   replace the nested policy/token folds exactly when the WHERE
   clause's conjuncts pin policy and token (and, for the lookup-row
   form, a positive qty guard). *)
let rec conjuncts e = match e.node with
  | Binary("and",a,b) -> conjuncts a @ conjuncts b
  | _ -> [e]
let rec names_in e = match e.node with
  | Name ns -> [ns]
  | Binary(_,a,b) -> names_in a @ names_in b
  | Unary(_,a) -> names_in a
  | Call(_,xs) -> List.concat_map names_in xs
  | IsNull(x,_) -> names_in x
  | IsArm(x,_,_) -> names_in x
  | Case(arms,else_) ->
      List.concat_map (fun (c,b)->names_in c @ names_in b) arms
      @ Option.fold ~none:[] ~some:names_in else_
  | Exists q | ScalarQuery q ->
      List.concat_map (fun (s,_)->names_in s) q.select
      @ Option.fold ~none:[] ~some:names_in q.where
      @ List.concat_map (fun (j:join)->
          Option.fold ~none:[] ~some:names_in j.on) q.joins
  | _ -> []
let mentions_alias alias e =
  List.exists (function a::_ -> a=alias | [] -> false) (names_in e)
let rec node_eq a b = match a,b with
  | Int x,Int y -> Z.equal x y
  | Bool x,Bool y -> x=y
  | Bytes x,Bytes y -> Bytes.equal x y
  | String x,String y -> x=y
  | Null,Null -> true
  | Name x,Name y -> x=y
  | Star,Star -> true
  | Call(f,xs),Call(g,ys) ->
      f=g && List.length xs=List.length ys
      && List.for_all2 (fun p q->node_eq p.node q.node) xs ys
  | Unary(f,x),Unary(g,y) -> f=g && node_eq x.node y.node
  | Binary(f,x1,y1),Binary(g,x2,y2) ->
      f=g && node_eq x1.node x2.node && node_eq y1.node y2.node
  | IsNull(x,f),IsNull(y,g) -> f=g && node_eq x.node y.node
  | IsArm(x,f,xs),IsArm(y,g,ys) -> f=g && xs=ys && node_eq x.node y.node
  | _,_ -> false
(* The conjunct [alias.col = other] (either orientation) whose other
   side does not mention [alias]; returns the whole conjunct and the
   other side. *)
let col_eq alias col cs =
  let hit = function
    | {node=Binary("=",{node=Name[a;c];_},other);_} when a=alias && c=col
      && not (mentions_alias alias other) -> Some other
    | {node=Binary("=",other,{node=Name[a;c];_});_} when a=alias && c=col
      && not (mentions_alias alias other) -> Some other
    | _ -> None in
  let rec go = function
    | [] -> None
    | c::rest -> (match hit c with Some other -> Some (c,other) | None -> go rest) in
  go cs
let total_side e = match e.node with
  | Name _ | Int _ | Bytes _ | String _ -> true
  | _ -> false
let qty_guard alias cs =
  let is col e = match e.node with Name [a;c] -> a=alias && c=col | _ -> false in
  let lit = function {node=Int k;_} -> Some k | _ -> None in
  List.exists (function
    | {node=Binary(">=",x,y);_} when is "qty" x ->
        (match lit y with Some k -> Z.compare k Z.one >= 0 | None -> false)
    | {node=Binary(">",x,y);_} when is "qty" x ->
        (match lit y with Some k -> Z.compare k Z.zero >= 0 | None -> false)
    | {node=Binary("<=",x,y);_} when is "qty" y ->
        (match lit x with Some k -> Z.compare k Z.one >= 0 | None -> false)
    | {node=Binary("<",x,y);_} when is "qty" y ->
        (match lit x with Some k -> Z.compare k Z.zero >= 0 | None -> false)
    | _ -> false) cs
let combine_presence sp xs =
  let ps = List.filter_map (fun (x:S.value) -> x.present) xs in
  match ps with [] -> None | h::t -> Some (List.fold_left (both sp) h t)
let option_value sp ty value =
  match ty with
  | IR.TOption o ->
      let some = "__cql_option" in
      let arms yes no = [
        {IR.arm_tag=o.some_tag; binders=[some,o.elem]; arm_body=yes};
        {IR.arm_tag=o.none_tag; binders=[]; arm_body=no}] in
      {S.ty=o.elem;
       present=Some(IR.EMatchVariant(value,arms (truth sp) (falsehood sp),sp));
       value=IR.EMatchVariant(value,arms (IR.EVar(some,sp))
          (IR.EReject(o.elem,"NULL option projection",sp)),sp)}
  | _ -> scalar ty value
let rec type_of env sp = function
  | BytesTy None -> IR.TBytes
  | BytesTy (Some 28) -> IR.THash28
  | BytesTy (Some 32) -> IR.THash32
  | BytesTy (Some _) -> fail sp "BYTES supports unconstrained bytes, BYTES(28), or BYTES(32)"
  | Named ("int"|"integer"|"bigint"|"smallint"|"numeric") -> IR.TInt
  | Named ("bool"|"boolean") -> IR.TBool
  | Named ("bytes"|"bytea") -> IR.TBytes
  | Named ("data"|"plutus_data") -> IR.TOpaqueData
  | Named ("posix_time"|"timestamp") -> IR.TPosixTime
  | Named name -> (match List.assoc_opt name env with Some t -> t
      | None ->
          let msg, help = suggest ~kind:"type" ~name
            (List.map fst env @ ["int";"bool";"bytes";"data";"posix_time"]) in
          fail ?help sp msg)
  | ListTy t -> IR.TList (type_of env sp t)
  | MapTy (k,v) -> IR.TMap {key=type_of env sp k;value=type_of env sp v}
  | OptionTy t -> IR.TOption {some_tag=0;none_tag=1;elem=type_of env sp t}
let unique sp what names =
  let rec go seen = function [] -> () | n::ns ->
    if List.mem n seen then fail sp ("duplicate " ^ what ^ " '" ^ n ^ "'"); go (n::seen) ns in go [] names
let resolve_types decls =
  List.fold_left (fun env d ->
    if List.mem_assoc d.type_name env then fail d.type_span ("duplicate type '"^d.type_name^"'");
    let fields fs = unique d.type_span "field" (List.map fst fs);
      List.map (fun(n,t)->n,type_of env d.type_span t) fs in
    let ty = match d.type_body with
      | Record fs -> IR.TRecord {name=d.type_name;constr_tag=0;arity=IR.Exact_arity;fields=fields fs}
      | Variant arms ->
          unique d.type_span "variant arm" (List.map(fun (a:variant_arm)->a.arm_name) arms);
          unique d.type_span "variant tag" (List.map(fun (a:variant_arm)->string_of_int a.arm_tag) arms);
          IR.TVariant {name=d.type_name;arms=List.map(fun (a:variant_arm)->
            {IR.arm_name=a.arm_name;arm_tag=a.arm_tag;arm_fields=fields a.arm_fields}) arms} in
    (d.type_name,ty)::env) [] decls
let rec project_name sp (v:S.value) = function
  | [] -> v
  | name::rest ->
      (match v.ty with
      | IR.TRecord r ->
          let rec find i = function
            | [] ->
                let msg, help = suggest ~kind:"field" ~name (List.map fst r.fields) in
                fail ?help sp msg
            | (n,t)::xs -> if n=name then i,t else find (i+1) xs in
          let i,t = find 0 r.fields in
          let p = option_value sp t (IR.EProject(v.value,i,sp)) in
          project_name sp {p with present=combine_presence sp [v;p]} rest
      | _ -> fail sp ("field '"^name^"' requires a record"))
let lookup_row env name =
  let rec frames = function
    | [] -> None
    | rows::rest -> match List.assoc_opt name rows with Some _ as r->r|None->frames rest in
  frames (env.rows::env.outer_rows)
let lookup env sp names =
  match names with
  | [] -> fail sp "empty name"
  | n::rest ->
      (* A qualified [alias.col] resolves against the row alias when
         one exists, even if a datum/redeemer variable shares the
         alias name (the variable wins only for unqualified or
         non-row dotted paths). *)
      let row_hit =
        match rest with
        | _ :: _ -> lookup_row env n
        | [] -> None
      in
      (match row_hit with
       | Some row -> (
           match rest with
           | field :: tail -> project_name sp (S.get sp row field) tail
           | [] -> assert false)
       | None -> (
      (match List.assoc_opt n env.vars with
       | Some v -> project_name sp v rest
       | None -> match rest with
         | field::tail ->
             let row = match lookup_row env n with
               | Some r -> r
               | None when S.singleton n -> S.singleton_row ~purpose:env.purpose sp n
               | None ->
                   let aliases = List.map fst env.rows @ List.map fst env.ctes
                     @ S.known_relations in
                   let msg, help = suggest ~kind:"relation alias" ~name:n aliases in
                   fail ?help sp msg in
             project_name sp (S.get sp row field) tail
         | [] ->
             let rec search = function
               | [] ->
                  let cols = List.concat_map (fun (_, r) -> List.map fst r.S.columns)
                    (env.rows @ List.concat env.outer_rows) in
                  let vars = List.map fst env.vars in
                  let msg, help = suggest ~kind:"name" ~name:n (vars @ cols) in
                  fail ?help sp msg
               | rows::rest ->
                   let found=List.filter_map(fun(_,r)->List.assoc_opt n r.S.columns) rows in
                   match found with [v]->v | []->search rest
                     | _->fail sp ("ambiguous column '"^n^"'") in
             search (env.rows::env.outer_rows))))

let key e = match e.node with Name ns -> Some(String.concat "." ns) | _ -> None
let rec guards e = match e.node with
  | IsNull(x,true) -> (match key x with Some s->[s] | None->[])
  | Binary("and",a,b) -> guards a @ guards b
  | _ -> []
let guarded env e = match key e with Some n -> List.mem n env.guards | None -> false
let expect sp ty (v:S.value) =
  if not(IR.equal_ty ty v.ty) then
    fail ~help:(Printf.sprintf "expected %s, found %s; add an explicit conversion (COALESCE for nullable values)"
                  (string_of_ty ty) (string_of_ty v.ty))
      sp (Printf.sprintf "expected %s, found %s" (string_of_ty ty) (string_of_ty v.ty));
  require_present sp v
let bytes_like = function IR.TBytes | IR.THash28 | IR.THash32 | IR.TAssetName -> true | _ -> false
let int_like = function IR.TInt | IR.TPosixTime -> true | _ -> false
let compatible a b = IR.equal_ty a b || (bytes_like a && bytes_like b) || (int_like a && int_like b)
let coerce sp ty (v:S.value) =
  if IR.equal_ty ty v.ty then v else
  if v.ty=IR.TUnit && v.present<>None then
    {v with ty; value=IR.EReject(ty,"NULL",sp)}
  else if bytes_like ty && bytes_like v.ty then
    {v with ty; value=IR.EUnop(IR.DecodeData ty, IR.EUnop(IR.EncodeData v.ty,v.value,sp),sp)}
  else if int_like ty && int_like v.ty then
    {v with ty; value=IR.EUnop(IR.DecodeData ty, IR.EUnop(IR.EncodeData v.ty,v.value,sp),sp)}
  else fail ~help:(Printf.sprintf "expected %s, found %s" (string_of_ty ty) (string_of_ty v.ty))
      sp (Printf.sprintf "expected %s, found %s: incompatible types" (string_of_ty ty) (string_of_ty v.ty))
(* Check primitives even when SQL can discard their result (EXISTS and
    COUNT projections). Reuse the backend's type rules on typed placeholders. *)
let primitive_type sp types make =
  let names=List.mapi(fun i ty->"CQL_TYPE_"^string_of_int i,ty) types in
  let program={IR.prog_name="CardaQLType"; language_id = Some "cardaql";purpose=None;script_params=[];
    check_policy=IR.Strict_lengths;source_path=sp.Cabol_backend.Diagnostic.filename;
    fns=[];body=IR.EUnit sp} in
  match IR.typeof_expr program names (make(List.map(fun(n,_)->IR.EVar(n,sp)) names)) with
  | Ok ty -> ty
  | Error d -> refuse d.code sp d.message
let rec contains_aggregate e = match e.node with
  | Call(("sum"|"sum0"|"count"|"min"|"max"),_) -> true
  | Binary(_,a,b) -> contains_aggregate a || contains_aggregate b
  | Unary(_,a) -> contains_aggregate a
  | IsNull(x,_) -> contains_aggregate x
  | Case(arms,otherwise) ->
      (* Wave-5A 4a: CASE-wrapped aggregates must be detected so the
         scalar-query aggregate route (not per-row) lowers them. *)
      List.exists (fun (c,b) -> contains_aggregate c || contains_aggregate b) arms
      || Option.fold ~none:false ~some:contains_aggregate otherwise
  | Call(_,xs) -> List.exists contains_aggregate xs
  | _ -> false
let rec is_closed_expr e = match e.node with
  | Int _ | Bool _ | Bytes _ | String _ | Null -> true
  | Unary(_,a) -> is_closed_expr a
  | Binary(_,a,b) -> is_closed_expr a && is_closed_expr b
  | IsNull(x,_) -> is_closed_expr x
  | Case(arms,otherwise) ->
      List.for_all (fun (c,b) -> is_closed_expr c && is_closed_expr b) arms
      && Option.fold ~none:true ~some:is_closed_expr otherwise
  | Call(_,xs) -> List.for_all is_closed_expr xs
  | _ -> false
let name_of_select sp (e,alias) = match alias,e.node with
  | Some n,_ -> n | None,Name ns -> List.hd(List.rev ns)
  | _ -> fail sp "a computed CTE column requires AS name"
let query_unordered env q =
  let rec relation seen name =
    if S.map_backed name then true else
    if List.mem name seen then false else
    match List.assoc_opt name env.ctes with
    | None -> false
    | Some q -> query (name::seen) q
  and query seen q =
    Option.fold ~none:false ~some:(fun r->relation seen r.table) q.from ||
    List.exists(fun j->relation seen j.relation.table) q.joins in
  query [] q
let add_ctes env ctes =
  unique (match ctes with (_,q)::_->q.query_span | [] -> {Cabol_backend.Diagnostic.filename="";line_start=1;line_end=1;col_start=1;col_end=1})
    "CTE" (List.map fst ctes);
  {env with ctes=List.rev ctes @ env.ctes}
let query_checks env q =
  let clause_span sp_opt fallback = Option.value sp_opt ~default:fallback in
  if q.group_by<>[] then
    refuse "CQL-E3022" (clause_span q.group_span q.query_span)
      "dynamic GROUP BY is not statically bounded; use a filtered aggregate";
  if q.order_by<>[] then
    if query_unordered env q then
      refuse "CQL-E3024" (clause_span q.order_span q.query_span)
        "ORDER BY is forbidden on unordered map-backed relations"
    else fail (clause_span q.order_span q.query_span)
      "ORDER BY is not part of bounded validator queries";
  if q.limit<>None then
    if query_unordered env q then
      refuse "CQL-E3024" (clause_span q.limit_span q.query_span)
        "LIMIT is forbidden on unordered map-backed relations"
    else fail (clause_span q.limit_span q.query_span)
      "LIMIT is not part of bounded validator queries";
  if q.offset<>None then
    if query_unordered env q then
      refuse "CQL-E3024" (clause_span q.offset_span q.query_span)
        "OFFSET is forbidden on unordered map-backed relations"
    else fail (clause_span q.offset_span q.query_span)
      "OFFSET is not part of bounded validator queries"
let relation_singleton env name =
  let rec relation seen name =
    if List.mem name seen then false else
    match List.assoc_opt name env.ctes with
    | None -> S.singleton name || List.mem_assoc name env.vars
    | Some q ->
        if List.exists(fun(e,_)->contains_aggregate e) q.select then true
        else Option.fold ~none:true ~some:(fun r->relation (name::seen) r.table) q.from &&
          List.for_all(fun j->relation (name::seen) j.relation.table) q.joins in
  relation [] name
let binop sp = function
  | "+"->IR.Add|"-"->IR.Sub|"*"->IR.Mul|"/"->IR.Div|"%"->IR.Mod
  | "="->IR.Eq|"<>"|"!="->IR.Neq|"<"->IR.Lt|"<="->IR.Lte|">"->IR.Gt|">="->IR.Gte
  | "and"->IR.And|"or"->IR.Or|op->fail sp ("unknown operator "^op)
let comparison = function "="|"<>"|"!="|"<"|"<="|">"|">="->true|_->false
let rec expr ?(aggregate_ok=false) env e : S.value =
  let sp=e.span in
  match e.node with
  | Int n -> scalar IR.TInt (IR.EInt(n,sp))
  | Bool b -> scalar IR.TBool (IR.EBool(b,sp))
  | Bytes b -> scalar IR.TBytes (IR.EBytes(b,sp))
  | String s -> scalar IR.TBytes (S.str sp s)
  | Null -> S.nullable IR.TUnit (falsehood sp) (IR.EReject(IR.TUnit,"NULL",sp))
  | Name ns -> lookup env sp ns
  | Star -> fail sp "'*' is only valid in COUNT(*) or a CTE projection"
  | Unary("not",x) ->
      let v=expr ~aggregate_ok {env with negating=not env.negating} x in
      scalar IR.TBool (IR.EUnop(IR.Not,expect sp IR.TBool v,sp))
  | Unary(("-"|"+" as op),x) ->
      let v=expr ~aggregate_ok env x in
      let a=require_present sp v in
      if not(int_like v.ty) then fail sp "unary arithmetic requires an integer";
      scalar (if op="+" then v.ty else IR.TInt) (if op="+" then a else IR.EUnop(IR.Neg,a,sp))
  | Unary(op,_) -> fail sp ("unknown unary operator "^op)
  | Binary("and",a,b) ->
      let env={env with guards=guards e @ env.guards} in
      let a=expr ~aggregate_ok env a and b=expr ~aggregate_ok env b in
      scalar IR.TBool (bin sp IR.And (expect sp IR.TBool a) (expect sp IR.TBool b))
  | Binary(op,a,b) ->
      let va=expr ~aggregate_ok env a and vb=expr ~aggregate_ok env b in
      let va=if va.ty=IR.TUnit then coerce sp vb.ty va else va in
      let vb=if vb.ty=IR.TUnit then coerce sp va.ty vb else vb in
      let cmp=comparison op in
      if cmp && (op="<>" || op="!=" || env.negating) &&
         ((va.present<>None && not(guarded env a)) || (vb.present<>None && not(guarded env b))) then
        refuse "CQL-E3018" sp "negated nullable comparison requires IS NOT NULL or COALESCE";
      let operation=binop sp op in
      let result_ty=primitive_type sp [va.ty;vb.ty] (function
        | [a;b]->bin sp operation a b | _->assert false) in
      let value=bin sp operation va.value vb.value in
      if cmp then scalar IR.TBool (IR.EIf(both sp (present sp va) (present sp vb),value,falsehood sp,sp))
      else if op="or" then scalar IR.TBool (bin sp IR.Or (expect sp IR.TBool va) (expect sp IR.TBool vb))
      else {S.ty=result_ty;value;present=combine_presence sp [va;vb]}
  | IsNull(x,not_null) ->
      let v=expr ~aggregate_ok:true env x in
      let p=present sp v in
      scalar IR.TBool (if not_null then p else IR.EUnop(IR.Not,p,sp))
  | IsArm _ -> fail sp "typed variant patterns are only valid as CASE WHEN arms"
  | Case(arms,otherwise) -> case_expr ~aggregate_ok env sp arms otherwise
  | Exists q ->
      let env={env with negating=false} in
      if List.exists(fun(e,_)->contains_aggregate e) q.select then (
        List.iter(fun(e,_)->ignore(scalar_query ~aggregate_ok:true env {q with select=[e,None]})) q.select;
        scalar IR.TBool (truth sp))
      else scalar IR.TBool (rows_for env q IR.TBool (falsehood sp)
        (fun env a ->
          List.iter(fun(e,_)->match e.node with Star->()|_->ignore(expr env e)) q.select;
          bin sp IR.Or a (truth sp)))
  | ScalarQuery q -> scalar_query ~aggregate_ok env q
  | Call("coalesce",[]) -> fail sp "COALESCE requires at least two arguments"
  | Call("coalesce",xs) ->
      (match coalesce_sum0 env xs sp with
       | Some v -> v
       | None ->
      if List.length xs<2 then fail sp "COALESCE requires at least two arguments";
      let vs=List.map(expr ~aggregate_ok:true {env with negating=false}) xs in
      let ty=(List.find_opt(fun (v:S.value)->v.ty<>IR.TUnit) vs |> Option.value ~default:(List.hd vs)).ty in
      let ty=if bytes_like ty then IR.TBytes else if int_like ty then IR.TInt else ty in
      let vs=List.map(coerce sp ty) vs in
      let rec lower = function
        | [] -> IR.EReject(ty,"COALESCE has no non-null value",sp)
        | v::rest -> if not(IR.equal_ty ty v.S.ty) then
            fail ~help:(Printf.sprintf "COALESCE arguments must share one type: expected %s, found %s"
                          (string_of_ty ty) (string_of_ty v.S.ty))
              sp (Printf.sprintf "expected %s, found %s: COALESCE argument types differ"
                      (string_of_ty ty) (string_of_ty v.S.ty));
            (match v.present with None->v.value|Some p->IR.EIf(p,v.value,lower rest,sp)) in
      let all_nullable=List.for_all(fun(v:S.value)->v.present<>None) vs in
      let p=if all_nullable then Some(List.fold_left(fun a v->bin sp IR.Or a (present sp v)) (falsehood sp) vs) else None in
      {S.ty=ty;value=lower vs;present=p})
  | Call(("pays_pkh"|"pays_script"|"has_datum_hash" as fn),[r;arg]) ->
      let row=match r.node with Name[n]->(match lookup_row env n with
        |Some r->r|None when S.singleton n->S.singleton_row ~purpose:env.purpose sp n
        |None->
            let msg, help = suggest ~kind:"output alias" ~name:n
              (List.map fst env.rows @ S.known_relations) in
            fail ?help sp msg)|_->fail sp "payment predicate requires an output relation alias" in
      let o=match row.output with Some o->o|None->fail sp "payment predicate requires tx_outputs or an input relation" in
      let a=expr env arg in let a=require_present sp a in
      let value=match fn with
        |"pays_pkh"->IR.ETxOutProj(IR.OutPaysPkh a,o,sp)
        |"pays_script"->IR.ETxOutProj(IR.OutPaysScript a,o,sp)
        |_ -> let h=S.get sp row "datum_hash" in
            IR.EIf(present sp h,bin sp IR.Eq h.value a,falsehood sp,sp) in
      scalar IR.TBool value
  | Call(("validity_starts_at_or_after"|"validity_ends_before" as fn),[x]) ->
      let x=expr env x in scalar IR.TBool (IR.EFence((if fn="validity_starts_at_or_after" then IR.StartsAtOrAfter else IR.EndsBefore),require_present sp x,sp))
  | Call("encode_data",[x]) ->
      let x=expr env x in
      {S.ty=IR.TOpaqueData; value=IR.EUnop(IR.EncodeData x.ty,x.value,sp); present=x.present}
  | Call(("blake2b_256"|"blake2b_224"|"sha2_256"|"sha3_256"|"serialise_data"|"length" as fn),[x]) ->
      let x=expr env x in
      let op,ty=match fn with
        |"blake2b_256"->IR.Blake2b_256,IR.TBytes|"blake2b_224"->IR.Blake2b_224,IR.TBytes
        |"sha2_256"->IR.Sha2_256,IR.TBytes|"sha3_256"->IR.Sha3_256,IR.TBytes
        |"serialise_data"->IR.SerialiseData,IR.TBytes|_->IR.ByteLength,IR.TInt in
      let actual=primitive_type sp [x.ty] (function [a]->IR.EUnop(op,a,sp)|_->assert false) in
      if not(IR.equal_ty ty actual) then
        fail ~help:(Printf.sprintf "builtin %s: expected %s, found %s" fn (string_of_ty ty) (string_of_ty actual))
          sp (Printf.sprintf "builtin %s result type mismatch: expected %s, found %s"
                fn (string_of_ty ty) (string_of_ty actual));
      {S.ty=ty;value=IR.EUnop(op,x.value,sp);present=x.present}
  | Call(("count"|"sum"|"sum0"|"min"|"max" as fn),args) ->
      (match env.aggregate_query with
      | None -> fail sp "aggregate functions require a SELECT query"
      | Some q ->
          if fn<>"count" && fn<>"sum0" && not aggregate_ok then
            refuse "CQL-E3018" sp "SUM, MIN and MAX are nullable and require COALESCE";
          aggregate {env with aggregate_query=None} q fn args sp)
  | Call(fn,args) ->
      let args=List.map(expr env) args in
      let arguments fields =
        if List.length fields<>List.length args then
          fail ~help:(Printf.sprintf "expected %d argument(s), found %d" (List.length fields) (List.length args))
            sp (Printf.sprintf "expected %d argument(s), found %d: constructor arity differs from its type declaration"
                  (List.length fields) (List.length args));
        List.map2(fun(_,ty) v->require_present sp (coerce sp ty v)) fields args in
      (match List.assoc_opt fn env.types with
      | Some(IR.TRecord r as ty) -> scalar ty (IR.EMakeRecord(ty,arguments r.fields,sp))
      | _ ->
          let candidates=List.concat_map(function _,IR.TVariant v as entry ->
            List.filter_map(fun (a:IR.variant_arm)->if a.arm_name=fn then Some(snd entry,a) else None) v.arms
            |_->[]) env.types in
          match candidates with
          |[ty,arm]->scalar ty (IR.EMakeVariant(ty,arm.IR.arm_tag,arguments arm.IR.arm_fields,sp))
          |_ ->
              let arms = List.concat_map (function _, IR.TVariant v ->
                List.map (fun (a:IR.variant_arm)->a.arm_name) v.arms | _ -> []) env.types in
              let builtins = ["coalesce";"pays_pkh";"pays_script";"has_datum_hash";
                "blake2b_256";"blake2b_224";"sha2_256";"sha3_256";"serialise_data";
                "length";"count";"sum";"sum0";"min";"max";"encode_data"] in
              let msg, help = suggest ~kind:"function" ~name:fn
                (List.map fst env.types @ arms @ builtins) in
              fail ?help sp msg)
and case_expr ?(aggregate_ok=false) env sp arms otherwise =
  match arms with
  | ({node=IsArm(scrut,_,_);_},_)::_ ->
      let value=expr env scrut in
      let variants=match value.ty with IR.TVariant v->v.arms|_->fail sp "typed CASE requires a declared variant" in
      let lowered=List.map(fun (cond,body)->match cond.node with
        | IsArm(s,name,names) ->
            if s.node<>scrut.node then fail cond.span "all typed CASE arms must scrutinize the same value";
            let arm=match List.find_opt(fun(a:IR.variant_arm)->a.arm_name=name) variants with
              |Some a->a
               |None ->
                   let msg, help = suggest ~kind:"variant arm" ~name
                     (List.map (fun (a:IR.variant_arm)->a.arm_name) variants) in
                   fail ?help cond.span msg in
            if List.length names<>List.length arm.arm_fields then
              fail ~help:(Printf.sprintf "expected %d pattern binding(s), found %d"
                            (List.length arm.arm_fields) (List.length names))
                cond.span (Printf.sprintf "expected %d pattern binding(s), found %d: variant pattern arity does not match declaration"
                             (List.length arm.arm_fields) (List.length names));
            unique cond.span "pattern binding" names;
            let binds=List.map2(fun n (_,t)->n,t) names arm.arm_fields in
            let env={env with vars=List.map(fun(n,t)->n,option_value sp t (IR.EVar(n,sp))) binds @ env.vars} in
            let result=expr ~aggregate_ok env body in
            ({IR.arm_tag=arm.arm_tag;binders=binds;arm_body=require_present body.span result},result.ty)
        | _ ->fail cond.span "typed CASE cannot mix pattern arms and Boolean arms") arms in
      if otherwise<>None then fail sp "typed CASE must enumerate every variant arm instead of ELSE";
      let tags=List.map(fun(a,_)->a.IR.arm_tag) lowered in
      if List.sort compare tags <> List.sort compare(List.map(fun(a:IR.variant_arm)->a.arm_tag) variants) then
        fail sp "typed CASE must cover every declared variant arm exactly once";
      let ty=match lowered with (_,t)::_->t|[]->IR.TUnit in
      scalar ty (IR.EMatchVariant(require_present sp value,List.map fst lowered,sp))
  | _ ->
      let fallback=Option.map(expr ~aggregate_ok env) otherwise in
      let lowered=List.map(fun(c,b)->expect c.span IR.TBool (expr ~aggregate_ok env c),
        expr ~aggregate_ok {env with guards=guards c @ env.guards} b) arms in
      let vs=List.map snd lowered @ Option.to_list fallback in
      let candidate=List.find_opt(fun(v:S.value)->v.ty<>IR.TUnit) vs in
      let ty=match candidate with Some v->v.ty|None->IR.TUnit in
      let ty=if bytes_like ty then IR.TBytes else if int_like ty then IR.TInt else ty in
      let lowered=List.map(fun(c,v)->c,coerce sp ty v) lowered in
      let fallback=Option.map(coerce sp ty) fallback in
      let default=Option.value fallback ~default:(S.nullable ty (falsehood sp) (IR.EReject(ty,"NULL CASE",sp))) in
      let value=List.fold_right(fun(c,v) rest->IR.EIf(c,v.S.value,rest,sp)) lowered default.value in
      let p=if default.present=None && List.for_all(fun(_,v)->v.S.present=None) lowered then None else
        Some(List.fold_right(fun(c,v) rest->IR.EIf(c,present sp v,rest,sp)) lowered (present sp default)) in
      {S.ty=ty;value;present=p}

and scalar_query ~aggregate_ok env q =
  let env=add_ctes env q.ctes in
  query_checks env q;
  match q.select with
  | [(e,_)] when contains_aggregate e ->
      expr ~aggregate_ok {env with aggregate_query=Some q} e
  | [(e,_)] ->
      (* Presence and cardinality are separate: a NULL row still counts. *)
      let result_ty=ref None in
      ignore(rows_for env q IR.TBool (falsehood e.span) (fun env a->
        let v=expr env e in result_ty:=Some v.ty;a));
      let ty=Option.get !result_ty in
      let opt=IR.TVariant{name="CardaQLScalarValue";arms=[
        {IR.arm_name="some";arm_tag=0;arm_fields=["value",ty]};
        {IR.arm_name="none";arm_tag=1;arm_fields=[]}]} in
      let state=IR.TRecord{name="CardaQLScalarState";constr_tag=0;arity=IR.Exact_arity;
        fields=["seen",IR.TBool;"item",opt]} in
      let sp=q.query_span in
      let make seen item=IR.EMakeRecord(state,[seen;item],sp) in
      let none=IR.EMakeVariant(opt,1,[],sp) in
      let folded=rows_for env q state (make (falsehood sp) none) (fun env a->
        let v=expr env e in
        IR.EIf(IR.EProject(a,0,sp),IR.EReject(state,"scalar query returned multiple rows",sp),
          make (truth sp) (IR.EIf(present sp v,IR.EMakeVariant(opt,0,[v.value],sp),none,sp)),sp)) in
      let item=IR.EProject(folded,1,sp) in
      let arm yes no = [
        {IR.arm_tag=0;binders=["__cql_result",ty];arm_body=yes};
        {IR.arm_tag=1;binders=[];arm_body=no}] in
      {S.ty=ty;present=Some(IR.EMatchVariant(item,arm (truth sp) (falsehood sp),sp));
       value=IR.EMatchVariant(item,arm (IR.EVar("__cql_result",sp)) (IR.EReject(ty,"NULL scalar query",sp)),sp)}
  | _ ->fail q.query_span "a scalar SELECT requires exactly one column"
(* [COALESCE((SELECT SUM(e) FROM ...), 0)] fuses to the plain
   0-initialized [SUM0] fold: no seen/value record, no option
   boxing, and the aggregate expression is evaluated once instead
   of once per projection of its (present, value) pair. *)
and coalesce_sum0 env xs _sp =
  match xs with
  | [ {node=ScalarQuery q; _}; {node=Int z; _} ] when Z.equal z Z.zero ->
      (match q.select with
       | [({node=Call("sum",args); _}, _)] ->
           Some (aggregate env q "sum0" args _sp)
       | _ -> None)
  | _ -> None
(* [SUM(a.qty)] over [FROM tx_outputs o JOIN tx_output_assets a]
   with WHERE conjuncts pinning [a.policy_id]/[a.asset_name] fuses
   to one [OutAsset] lookup per outer row: an absent map entry
   contributes 0, exactly the SUM contribution of the nested folds. *)
and asset_sum_fusion env q arg sp =
  match arg.node with
  | Name [alias; "qty"] ->
      let joins =
        List.filter
          (fun (j:join) ->
            j.relation.alias = alias
            && (j.relation.table = "tx_output_assets"
                || j.relation.table = "tx_input_assets")
            && not (List.mem_assoc j.relation.table env.ctes))
          q.joins
      in
      (match joins with
       | [j] ->
           let idxcol =
             if j.relation.table = "tx_input_assets" then "input_idx"
             else "output_idx"
           in
           let outer =
             match j.on with
             | Some {node=Binary("=",
                 {node=Name[a;c];_},{node=Name[o;col];_});_}
               when a = alias && c = idxcol && col = "idx" -> Some o
             | Some {node=Binary("=",
                 {node=Name[o;col];_},{node=Name[a;c];_});_}
               when a = alias && c = idxcol && col = "idx" -> Some o
             | _ -> None
           in
           (match outer with
            | None -> None
            | Some outer_alias ->
                let conj =
                  match q.where with None -> [] | Some w -> conjuncts w
                in
                (match col_eq alias "policy_id" conj,
                       col_eq alias "asset_name" conj with
                 | Some (eqp, pe), Some (eqt, te)
                   when total_side pe && total_side te ->
                     let rest =
                       List.filter
                         (fun c ->
                           not (node_eq c.node eqp.node
                                || node_eq c.node eqt.node))
                         conj
                     in
                     let expected =
                       if j.relation.table = "tx_input_assets"
                       then "tx_inputs"
                       else "tx_outputs"
                     in
                     let outer_ok =
                       let rel_of_alias a =
                         match q.from with
                         | Some r when r.alias = a -> Some r
                         | _ ->
                             Option.map
                               (fun (j2 : join) -> j2.relation)
                               (List.find_opt
                                  (fun (j2 : join) ->
                                    j2.relation.alias = a)
                                  q.joins)
                       in
                       (match rel_of_alias outer_alias with
                        | Some r ->
                            r.table = expected
                            && not (List.mem_assoc r.table env.ctes)
                        | None -> false)
                     in
                     if not outer_ok then None
                     else if List.exists (mentions_alias alias) rest then None
                     else if
                       List.exists
                         (fun (j2:join) ->
                           j2.relation.alias <> alias
                           && (match j2.on with
                               | Some o -> mentions_alias alias o
                               | None -> false))
                         q.joins
                     then None
                     else
                       let where' =
                         match rest with
                         | [] -> None
                         | c :: cs ->
                             Some
                               (List.fold_left
                                  (fun acc c ->
                                    { node = Binary ("and", acc, c)
                                    ; span = acc.span })
                                  c cs)
                       in
                       let q' =
                         { q with
                           joins =
                             List.filter
                               (fun j2 -> j2.relation.alias <> alias)
                               q.joins
                         ; where = where' }
                       in
                       Some
                         (rows_for env q' IR.TInt (int sp 0) (fun env' a ->
                            let orow =
                              match lookup_row env' outer_alias with
                              | Some r -> r
                              | None ->
                                  fail sp
                                    "asset sum join refers to an unknown outer row"
                            in
                            let out =
                              match orow.S.output with
                              | Some o -> o
                              | None ->
                                  fail sp
                                    "asset sum join requires an output/input row"
                            in
                            let pv = expr env' pe and tv = expr env' te in
                            if not (bytes_like pv.ty && bytes_like tv.ty)
                            then
                              fail sp
                                "asset sum fusion requires bytes-like policy and token"
                            else
                              let qty =
                                IR.ETxOutProj
                                  ( IR.OutAsset
                                      { policy = pv.value
                                      ; token = tv.value }
                                  , out, sp )
                              in
                              IR.EIf
                                ( both sp (present sp pv) (present sp tv)
                                , bin sp IR.Add a qty
                                , a, sp )))
                 | _ -> None))
       | _ -> None)
  | _ -> None
and aggregate env q fn args sp =
  let arg=match args with [x]->x
    |_->fail ~help:(Printf.sprintf "expected 1 argument, found %d" (List.length args))
        sp (Printf.sprintf "expected 1 argument, found %d: aggregate requires exactly one argument" (List.length args)) in
  if fn="count" then
    scalar IR.TInt (rows_for env q IR.TInt (int sp 0) (fun env a->
      let p=match arg.node with Star->truth sp|_->present sp (expr env arg) in
      IR.EIf(p,bin sp IR.Add a (int sp 1),a,sp)))
  else if fn="sum0" then
    (* Plain 0-initialized fold: no seen/value record per row. *)
    (match asset_sum_fusion env q arg sp with
     | Some fused -> scalar IR.TInt fused
     | None ->
         scalar IR.TInt (rows_for env q IR.TInt (int sp 0) (fun env a->
           let v=expr env arg in
           if not(IR.equal_ty v.ty IR.TInt || IR.equal_ty v.ty IR.TPosixTime) then
             fail arg.span (Printf.sprintf "expected int, found %s: numeric aggregate requires an integer" (string_of_ty v.ty));
           let v=coerce sp IR.TInt v in
           IR.EIf(present sp v,bin sp IR.Add a v.value,a,sp))))
  else
    let acc_ty=IR.TRecord{name="CardaQLAggregate";constr_tag=0;arity=IR.Exact_arity;
      fields=["seen",IR.TBool;"value",IR.TInt]} in
    let make seen value=IR.EMakeRecord(acc_ty,[seen;value],sp) in
    let folded=rows_for env q acc_ty (make (falsehood sp) (int sp 0)) (fun env a->
      let v=expr env arg in
      if not(IR.equal_ty v.ty IR.TInt || IR.equal_ty v.ty IR.TPosixTime) then
        fail arg.span (Printf.sprintf "expected int, found %s: numeric aggregate requires an integer" (string_of_ty v.ty));
      let v=coerce sp IR.TInt v in
      let seen=IR.EProject(a,0,sp) and old=IR.EProject(a,1,sp) in
      let next=match fn with
        |"sum"|"sum0"->bin sp IR.Add old v.value
        |"min"->IR.EIf(both sp seen (bin sp IR.Lt old v.value),old,v.value,sp)
        |_->IR.EIf(both sp seen (bin sp IR.Gt old v.value),old,v.value,sp) in
      IR.EIf(present sp v,make (truth sp) next,a,sp)) in
    {S.ty=IR.TInt;value=IR.EProject(folded,1,sp);
     present=if fn="sum0" then None else Some(IR.EProject(folded,0,sp))}
and rows_for env q acc_ty initial body =
  let env=add_ctes env q.ctes in
  let env={env with rows=[];outer_rows=env.rows::env.outer_rows} in
  unique q.query_span "relation alias"
    (Option.fold ~none:[] ~some:(fun r->[r.alias]) q.from @ List.map(fun j->j.relation.alias) q.joins);
  query_checks env q;
  let sp=q.query_span in
  let filtered env a =
    match q.where with
    | None -> body env a
    | Some w ->
        let env={env with guards=guards w @ env.guards} in
        let pred=expect w.span IR.TBool (expr env w) in
        IR.EIf(pred,body env a,a,sp) in
  let rec joins env remaining a = match remaining with
    | [] -> filtered env a
    | j::rest ->
        let r=j.relation in
        let finish row a =
          let env={env with rows=(r.alias,row)::env.rows;
            in_scan=env.in_scan || not(relation_singleton env r.table)} in
          let go=joins env rest a in
          match j.on with None->go |Some p->IR.EIf(expect p.span IR.TBool (expr env p),go,a,sp) in
        if relation_singleton env r.table then scan_relation env r acc_ty a finish
        else if not(List.mem_assoc r.table env.ctes) && (r.table="tx_output_assets" || r.table="tx_input_assets") then (
          if List.exists(fun(_,row)->row.S.unordered) env.rows then
            refuse "CQL-E3021" j.join_span "multiple asset joins would form an unbounded Cartesian product";
          let idxcol=if r.table="tx_input_assets" then "input_idx" else "output_idx" in
          let rec correlation e = match e.node with
            | Binary("and",x,y) -> (match correlation x with Some _ as c->c|None->correlation y)
            | Binary("=",{node=Name[a;b];_},{node=Name[c;d];_}) ->
                if a=r.alias && b=idxcol && d="idx" then Some c
                else if c=r.alias && d=idxcol && b="idx" then Some a else None
            | _ ->None in
          let outer=Option.bind j.on correlation in
          let outer=match outer with Some n->(match List.assoc_opt n env.rows with Some r->r|None->fail sp "asset join refers to an unknown outer row")
            |None->refuse "CQL-E3021" j.join_span "asset joins require asset.output_idx = output.idx (or input_idx = input.idx)" in
          let expected=if r.table="tx_input_assets" then "tx_inputs" else "tx_outputs" in
          if outer.S.source<>Some expected then
            refuse "CQL-E3021" j.join_span "asset join must refer to its corresponding tx_inputs or tx_outputs row";
          let out=match outer.output with Some o->o|None->fail sp "asset join requires an output/input row" in
          (match asset_lookup_fusion env q r j out (S.get sp outer "idx").value a finish with
           | Some term -> term
           | None -> S.assets ~fresh:env.fresh sp ~input:(r.table="tx_input_assets") out (S.get sp outer "idx").value acc_ty a finish))
        else refuse "CQL-E3021" j.join_span "unbounded N×M joins are forbidden; join a singleton or the current UTXO's asset relation"
  in
  match q.from with
  | None -> joins env q.joins initial
  | Some r -> scan_relation env r acc_ty initial (fun row a->joins
      {env with rows=(r.alias,row)::env.rows;in_scan=env.in_scan || not(relation_singleton env r.table)} q.joins a)
(* A JOINed asset relation whose WHERE pins policy and token and
   guards [qty] positively contributes at most one row per outer
   UTXO (Value-map keys are unique), namely the [OutAsset] lookup
   row. The downstream ON/WHERE chain still decides whether that
   row exists, so EXISTS/COUNT/SUM consumers keep bag semantics. *)
and asset_lookup_fusion env q r j out idx a finish =
  let conj=match q.where with None->[]|Some w->conjuncts w in
  match col_eq r.alias "policy_id" conj, col_eq r.alias "asset_name" conj with
  | Some (_,pe),Some (_,te)
    when total_side pe && total_side te && qty_guard r.alias conj ->
      let pv=expr env pe and tv=expr env te in
      (* A nullable pin ([present = Some _]) must not fuse: the
         manufactured row's [qty] lookup would evaluate the pin's
         raw value on NULL rows (trapping) instead of taking the
         guarded unfused scan, whose comparisons are total. *)
      if pv.S.present <> None || tv.S.present <> None then None
      else if not (bytes_like pv.ty && bytes_like tv.ty) then None else
      let qty=IR.ETxOutProj(IR.OutAsset{policy=pv.value;token=tv.value},out,j.join_span) in
      let idxcol=if r.table="tx_input_assets" then "input_idx" else "output_idx" in
      let row=S.row ~unordered:true [
        idxcol,scalar IR.TInt idx;
        "policy_id",{(scalar pv.ty pv.value) with S.present=pv.present};
        "asset_name",{(scalar tv.ty tv.value) with S.present=tv.present};
        "qty",scalar IR.TInt qty] in
      Some (finish row a)
  | _ -> None
and scan_relation env r acc_ty initial body =
  match List.assoc_opt r.table env.ctes with
  | None ->
      (match List.assoc_opt r.table env.vars with
      | Some v -> (match v.S.ty with
          | IR.TRecord record ->
              let columns=List.mapi(fun i(n,t)->n,option_value r.relation_span t (IR.EProject(v.value,i,r.relation_span))) record.fields in
              body (S.row columns) initial
          | _ ->fail r.relation_span "a datum/redeemer relation requires a record type")
      | None ->
          if env.in_scan && not(S.singleton r.table) then
            refuse "CQL-E3021" r.relation_span "a nested collection scan would form an unbounded N×M cross-join; use a singleton query or a parent-to-asset JOIN";
          S.scan ~fresh:env.fresh ~purpose:env.purpose r.relation_span r.table acc_ty initial body)
  | Some q ->
      if List.mem (r.table,q.query_span) env.expanding then refuse "CQL-E3023" r.relation_span "recursive CTEs are forbidden";
      let env={env with expanding=(r.table,q.query_span)::env.expanding;rows=[];outer_rows=[]} in
      let make_row env =
        let columns=List.concat_map(fun ((e,_) as s)->match e.node with
          | Star->List.concat_map(fun(_,r)->r.S.columns) (List.rev env.rows)
          | _->[name_of_select e.span s,expr ~aggregate_ok:true env e]) q.select in
        unique q.query_span "projected column" (List.map fst columns);
        S.row ~unordered:(query_unordered env q) columns in
      if List.exists(fun(e,_)->contains_aggregate e) q.select then
        (* Mixed aggregate CTE (wave-5A 4b): scalarize only aggregate
           columns that way. A closed-constant column evaluates once
           (it must not vanish on zero rows or reject on many); a
           bare row-dependent column has no single value and is
           refused at compile time instead of rejected at runtime. *)
        let columns=List.map(fun ((e,_) as select)->
          name_of_select e.span select,
          if contains_aggregate e then
            let scalar={q with select=[e,None]} in
            scalar_query ~aggregate_ok:true env scalar
          else if is_closed_expr e then expr env e
          else refuse "CQL-E3025" e.span
            "a non-aggregate column in an aggregate CTE must be a closed constant; group or aggregate the row-dependent column") q.select in
        body (S.row ~unordered:(query_unordered env q) columns) initial
      else rows_for env q acc_ty initial (fun env a->body (make_row env) a)

let build_program ?(check_policy=IR.Strict_lengths) (m:module_) =
  let types=resolve_types m.types in
  let v=m.validator in
  let serial=ref 0 in let fresh stem=incr serial;"CQL_INTERNAL_"^stem^"_"^string_of_int !serial in
  let env={types;vars=[];rows=[];outer_rows=[];ctes=[];expanding=[];guards=[];purpose=v.purpose;fresh;aggregate_query=None;negating=false;in_scan=false} in
  (* Wave-5A 4c: validator-level CTEs go through [add_ctes] so duplicate
     names are rejected instead of silently first-wins shadowed. *)
  let env=add_ctes env v.ctes in
  let bindings=List.filter_map(fun(kind,decl)->Option.map(fun(name,ty)->
    if kind="datum" && v.purpose<>SC.Spending then fail v.validator_span "DATUM is only available for SPENDING";
    let ty=type_of types v.validator_span ty in
    let value=if kind="datum" then IR.EDatum(ty,v.validator_span) else IR.ERedeemer(ty,v.validator_span) in
    kind,name,ty,value) decl) ["datum",v.datum;"redeemer",v.redeemer] in
  unique v.validator_span "binding" (List.map(fun(_,n,_,_)->n) bindings);
  let vars=List.concat_map(fun(kind,n,t,_)->let value=option_value v.validator_span t (IR.EVar(n,v.validator_span)) in
    [n,value;kind,value]) bindings in
  let env={env with vars} in
  let predicates=List.map(fun a->let env={env with guards=guards a.predicate} in
    a,expect a.assertion_span IR.TBool (expr env a.predicate)) v.assertions in
  (* Invariants are checked against the same schema but never added to the
     validator's acceptance predicate. The proof route owns their obligation. *)
  List.iter(fun a->ignore(expect a.assertion_span IR.TBool (expr env a.predicate))) v.invariants;
  let body=List.fold_right(fun(a,p) rest->
    IR.ELet(fresh "assert",IR.TUnit,IR.ERequire(p,a.assertion_span),rest,a.assertion_span)) predicates (IR.EUnit v.validator_span) in
  let body=List.fold_right(fun(_,n,t,value) rest->IR.ELet(n,t,value,rest,v.validator_span)) bindings body in
  {IR.prog_name=v.validator_name; language_id = Some "cardaql";purpose=Some v.purpose;script_params=[];check_policy;
   source_path=m.path;fns=[];body}
