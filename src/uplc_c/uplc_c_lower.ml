(* Lexical C locals become SSA bindings. Structural loops carry an explicit
   state record, including break/return control, through the shared IR. *)
open Uplc_c_ast
module C = Uplc_c_check
module I = Cabol_backend.Cardano_ir
module M = C.M
module SC = Cabol_kernel.Script_context
let fail = C.fail
let rec root (e:expr) = match e.node with Name n->n|Member(x,_)->root x|_->fail e.at "assignment needs a local scalar or struct field"
let assigned s =
  let rec statement bound (s:stmt) = match s.stmt with
    | Assign(lhs,_,_) -> let n=root lhs in if List.mem n bound then [] else [n]
    | Block ss -> sequence bound ss
    | If(_,a,b) -> statement bound a @ Option.fold ~none:[] ~some:(statement bound) b
    | Switch(_,arms) -> List.concat_map(fun(_,ss)->sequence bound ss)arms
    | For(init,_,_,body) -> let bound=match init.stmt with Decl(_,_,n,_)->n::bound|_->bound in statement bound body
    | _ -> []
  and sequence bound = function
    | [] -> []
    | {stmt=Decl(_,_,n,_);_}::rest -> sequence (n::bound) rest
    | s::rest -> statement bound s @ sequence bound rest
  in statement [] s
let rec terminal (s:stmt) = match s.stmt with
  | Break | Return _ -> true
  | Block ss -> (match List.rev ss with x::_->terminal x|_->false)
  | If(_,a,Some b) -> terminal a && terminal b
  | _ -> false
let rec const_int c env (e:expr) =
  let open Z in
  match e.node with
  | Int z -> z
  | Name n -> (match (C.read env e.at n).ir with I.EInt(z,_)->z|_->fail e.at "a compile-time integer constant is required")
  | Unary("-",x) -> neg(const_int c env x)
  | Unary("+",x) -> const_int c env x
  | Binary(op,a,b) ->
      let a=const_int c env a and b=const_int c env b in
      (match op with "+"->add a b|"-"->sub a b|"*"->mul a b|"/" when not(equal b zero)->div a b|"%" when not(equal b zero)->rem a b|_->fail e.at "invalid integer constant expression")
  | _ -> fail e.at "a compile-time integer constant is required"
let integer_constant t z = match C.base t with
  | C.UInt width -> Z.extract z 0 width
  | _ -> z
let restore_scope outer inner =
  {C.vars=M.mapi(fun n old -> match M.find_opt n inner.C.vars with Some b->b|None->old)outer.C.vars;
    indexes=outer.C.indexes;arms=outer.C.arms}
(* Restore a shadowed declaration as well as dropping block-local names. *)
let restore_declarations outer inner ss =
  let locals=List.filter_map(fun s->match s.stmt with Decl(_,_,n,_)->Some n|_->None)ss in
  let env=restore_scope outer inner in
  {env with C.vars=List.fold_left(fun m n->match M.find_opt n outer.C.vars with None->M.remove n m|Some b->M.add n b m)env.C.vars locals}
let rec replace_field c at t old names rhs =
  (match t with C.Const _ -> fail at "cannot assign a const field"|_->());
  match names,C.base t with
  | [],_ -> C.coerce c at t rhs
  | n::rest,C.Record(_,_,fs) ->
      if not(List.mem_assoc n fs) then fail at ("unknown struct field "^n);
      I.EMakeRecord(C.ir_ty t,List.mapi(fun i (f,ft)->let e=I.EProject(old,i,at)in if f=n then replace_field c at ft e rest rhs else e)fs,at)
  | _ -> fail at "assignment through borrowed views or tagged-union fields is forbidden"
let field_path (e:expr) =
  let rec go e acc=match e.node with Name n->n,acc|Member(x,n)->go x (n::acc)|_->fail e.at "invalid assignment target" in go e []
type control = {
  result : C.typ;
  return : C.env -> I.expr -> I.expr;
  break : (C.env -> I.expr) option;
  continue : (C.env -> I.expr) option;
}
let rec stmts c flow env ss k = match ss with
  | [] -> k env
  | s::rest -> stmt c flow env s (fun env->stmts c flow env rest k)
and stmt c flow env (s:stmt) k =
  let at=s.at in
  match s.stmt with
  | Block ss ->
      let flow={flow with
        break=Option.map(fun f inner->f(restore_declarations env inner ss))flow.break;
        continue=Option.map(fun f inner->f(restore_declarations env inner ss))flow.continue} in
      stmts c flow env ss (fun inner->k(restore_declarations env inner ss))
  | Decl(t,is_const,n,init) ->
      let t=C.resolve c at t in
      let is_const=is_const || (match t with C.Const _ -> true | _ -> false) in
      (match t with C.View _->C.fail_code "UPLC-E3012" at "borrowed pointer views are permitted only as function parameters"|_->());
      (* Duplicate declarations in one block are rejected by [check_scope]. *)
      (match init with
       | None -> k {env with C.vars=M.add n {C.ty=t;current=None;writable=not is_const;used=ref false}env.C.vars}
       | Some e ->
           let ir=C.initialize c env at t e in
           let v=C.fresh c n in
           let current=if is_const && C.integer t then (try I.EInt(integer_constant t (const_int c env e),at) with C.Fail _->I.EVar(v,at)) else I.EVar(v,at) in
           I.ELet(v,C.ir_ty t,ir,k(C.bind env n t current (not is_const)),at))
  | Assign(lhs,op,rhs) ->
      let n,fields=field_path lhs in let b=C.lookup env at n in
      if not b.writable then fail at ("cannot assign to const/view '"^n^"'");
      let rhs=if op="=" then rhs else
        let op=String.sub op 0 (String.length op-1) in {node=Binary(op,lhs,rhs);at} in
      let v=C.expr c env rhs in
      let ir=if fields=[] then C.coerce c at b.ty v else replace_field c at b.ty (C.read env at n).ir fields v in
      let fresh=C.fresh c n in
      I.ELet(fresh,C.ir_ty b.ty,ir,k(C.bind env n b.ty (I.EVar(fresh,at))true),at)
  | Expr e ->
      let v=C.expr c env e in I.ELet(C.fresh c "discard",C.ir_ty v.ty,v.ir,k env,at)
  | If(test,yes,no) ->
      let v=C.expr c env test in
      I.EIf(C.bool c at v,stmt c flow env yes k,(match no with None->k env|Some s->stmt c flow env s k),at)
  | Return e ->
      let ir=match e with None when flow.result=C.Unit->I.EUnit at|None->fail at "non-void function must return a value"|Some e->C.initialize c env at flow.result e in
      flow.return env ir
  | Break -> (match flow.break with Some f->f env|None->fail at "break is only valid in a switch or loop")
  | Continue -> (match flow.continue with Some f->f env|None->fail at "continue is only valid in a loop")
  | Switch(test,arms) -> lower_switch c flow env at test arms k
  | For(init,test,step,body) -> lower_for c flow env at init test step body k
and lower_switch c flow env at test arms k =
  let k inner = k {inner with C.arms=env.C.arms; indexes=env.C.indexes} in
  List.iter(fun(_,ss)->match List.rev ss with []->()|last::_->if not(terminal last)then C.fail_code "UPLC-E3020" last.at "implicit switch fallthrough is forbidden; terminate each non-empty case with break or return")arms;
  let rec group = function
    | [] -> []
    | (label,[])::rest -> (match group rest with []->[label,[]]|(_,body)::_ as grouped->(label,body)::grouped)
    | x::rest -> x::group rest in
  let arms=group arms in
  let labels=List.map(fun(label,ss)->Option.map(const_int c env)label,ss)arms in
  let keys=List.map fst labels in
  if List.length(List.sort_uniq compare keys)<>List.length keys then fail at "duplicate switch label";
  let flow={flow with break=Some k} in
  let fallback env=match List.assoc_opt None labels with None->k env|Some ss->stmts c flow env ss k in
  match test.node with
  | Member(root,field) ->
      let v=C.expr c env root in
      (match C.base v.ty with
       | C.Variant(_,tag_field,_,vs) when tag_field=field ->
           List.iter(fun(key,_)->match key with None->()|Some z->if not(List.exists(fun a->Z.equal z (Z.of_int a.C.tag))vs)then fail at "case label does not belong to this variant tag")labels;
           I.EMatchVariant(v.ir,List.map(fun a->
             let binders=List.map(fun(n,t)->C.fresh c n,t)a.C.fields in
             let fields=List.map2(fun(n,t)(vn,_)->n,C.value t (I.EVar(vn,at)))a.fields binders in
             let env={env with C.arms=(C.path env root,a.name,fields)::env.C.arms}in
             let body=match List.assoc_opt (Some(Z.of_int a.tag))labels with Some ss->stmts c flow env ss k|None->fallback env in
             {I.arm_tag=a.tag;binders=List.map(fun(n,t)->n,C.ir_ty t)binders;arm_body=body})vs,at)
       | _ -> integer_switch c flow env at test labels fallback k)
  | _ -> integer_switch c flow env at test labels fallback k
and integer_switch c flow env at test labels fallback k =
  let v=C.expr c env test in if not(C.integer v.ty)then fail at "switch requires an integer or tagged-union tag";
  let name=C.fresh c "switch" in
  I.ELet(name,I.TInt,v.ir,List.fold_right(fun(label,ss)next->match label with None->next|Some z->I.EIf(I.EBinop(I.Eq,I.EVar(name,at),I.EInt(z,at),at),stmts c flow env ss k,next,at))labels(fallback env),at)
and lower_for c flow outer at init test step body k =
  let index,lo=match init.stmt with
    | Decl(t,_,n,Some lo) -> if not(C.integer(C.resolve c at t))then fail at "for index must have integer type";n,lo
    | _ -> C.fail_code "UPLC-E3015" at "bounded for requires a local integer index declaration" in
  let high=match test.node with
    | Binary("<",{node=Name n;_},hi) when n=index -> hi
    | _ -> C.fail_code "UPLC-E3015" at "bounded for requires index < collection.len or a static upper bound" in
  let valid_step=match step.stmt with
    | Assign({node=Name n;_},"+=",{node=Int z;_}) -> n=index && Z.equal z Z.one
    | Assign({node=Name n;_},"=",{node=Binary("+",{node=Name m;_},{node=Int z;_});_})->n=index && m=index && Z.equal z Z.one
    | _->false in
  if not valid_step then C.fail_code "UPLC-E3015" step.at "bounded for requires an increment of exactly one";
  if List.mem index (assigned body) then C.fail_code "UPLC-E3015" body.at "the loop body must not modify its induction variable";
  let mods=assigned body |> List.sort_uniq String.compare |> List.filter(fun n->M.mem n outer.C.vars && n<>index)in
  List.iter(fun n->ignore(C.read outer at n);if not(C.lookup outer at n).writable then fail at ("cannot assign const local "^n))mods;
  (* The finite fold carries modified outer locals and control state:
     0 continues, 1 breaks this loop, 2 returns from the surrounding function.
     A structural fold still visits its spine after a break, but executes no
     more user code. Range folds use the substrate's explicit stop predicate. *)
  let fields=List.map(fun n->n,(C.lookup outer at n).ty)mods in
  let state_ty=C.Record("loop_state",0,fields@["flow",C.Int;"return",flow.result])in
  let ir_state=C.ir_ty state_ty and nf=List.length fields in
  let state=C.fresh c "state" and idx=C.fresh c index in
  let state_expr=I.EVar(state,at)in
  let state_env={outer with C.vars=List.mapi(fun i (n,t)->n,{C.ty=t;current=Some(I.EProject(state_expr,i,at));writable=true;used=ref false})fields |> List.fold_left(fun m(n,b)->M.add n b m)outer.C.vars}in
  let state_env=C.bind state_env index C.Int (I.EVar(idx,at))false in
  let pack env flag result = I.EMakeRecord(ir_state,List.map(fun n->(C.read env at n).ir)mods@[C.int flag at;result],at)in
  let normal env=pack env 0 (C.default at flow.result)in
  let inner={flow with return=(fun env result->pack env 2 result);break=Some(fun env->pack env 1(C.default at flow.result));continue=Some normal}in
  let stopped=I.EBinop(I.Neq,I.EProject(state_expr,nf,at),C.int 0 at,at)in
  let init_state=pack outer 0 (C.default at flow.result)in
  let lowered=match high.node with
    | Member(xs,"len") ->
        if List.mem (root xs) (assigned body) then C.fail_code "UPLC-E3015" xs.at "a structural traversal must not reassign its collection or owning record";
        if not(Z.equal(const_int c outer lo)Z.zero)then C.fail_code "UPLC-E3015" lo.at "collection traversal starts at index zero";
        let coll=C.expr c outer xs in
        let coll=match C.base coll.ty with
          | C.Map(key,item) -> C.value (C.List(C.Pair(key,item))) (I.EMapEntries(coll.ir,at))
          | _ -> coll in
        let elem_ty=match C.base coll.ty with C.List t->t|_->fail high.at "collection length requires a list"in
        let elem=C.fresh c "element"in
        let items={node=Member(xs,"items");at=xs.at}in
        let ev=C.value elem_ty(I.EVar(elem,at))in
        let env={state_env with C.indexes=(C.path state_env xs,C.path state_env {node=Name index;at},ev)::(C.path state_env items,C.path state_env {node=Name index;at},ev)::state_env.C.indexes}in
        let body=stmt c inner env body normal in
        I.EFold({fold_coll=I.UserList coll.ir;fold_acc_ty=ir_state;fold_acc_init=init_state;fold_acc=state;fold_elem=elem;fold_index=idx;fold_pred=None;fold_body=I.EIf(stopped,state_expr,body,at)},at)
    | _ ->
        let low=const_int c outer lo and hi=const_int c outer high in
        let bound=Z.max Z.one (Z.sub hi low)in
        if not(Z.fits_int bound)||Z.gt bound(Z.of_int I.max_for_range_bound)then C.fail_code "UPLC-E3015" at "static loop bound exceeds the shared termination limit";
        I.EForRange({for_lo=I.EInt(low,lo.at);for_hi=I.EInt(hi,high.at);for_bound=Z.to_int bound;for_acc_ty=ir_state;for_acc_init=init_state;for_acc=state;for_index=idx;for_stop=Some stopped;for_body=stmt c inner state_env body normal},at)in
  let done_name=C.fresh c "loop_done"in let done_expr=I.EVar(done_name,at)in
  let env=List.mapi(fun i(n,t)->n,t,I.EProject(done_expr,i,at))fields |> List.fold_left(fun env(n,t,e)->C.bind env n t e true)outer in
  I.ELet(done_name,ir_state,lowered,I.EIf(I.EBinop(I.Eq,I.EProject(done_expr,nf,at),C.int 2 at,at),flow.return env (I.EProject(done_expr,nf+1,at)),k env,at),at)
let purpose at = function
  | "spending" -> SC.Spending | "minting" -> SC.Minting
  | "certifying" -> SC.Certifying | "rewarding" -> SC.Rewarding
  | "voting" -> SC.Voting | "proposing" -> SC.Proposing
  | n -> fail at ("unknown validator purpose "^n)
let rec check_scope c params (s:stmt) =
  match s.stmt with
  | Block ss ->
      let names=List.filter_map(fun s->match s.stmt with Decl(_,_,n,_)->Some n|_->None)ss @ params in
      if List.length names<>List.length(List.sort_uniq String.compare names)then fail s.at "duplicate declaration in the same scope";
      List.iter(check_scope c [])ss
  | If(_,a,b) -> check_scope c [] a; Option.iter(check_scope c [])b
  | For(_,_,_,b) -> check_scope c [] b
  | Switch(_,arms) -> List.iter(fun(_,ss)->List.iter(check_scope c [])ss)arms
  | Decl(t,_,_,_) -> ignore(C.resolve c s.at t)
  | _ -> ()
let lower_program ~filename ?(check_policy=I.Strict_lengths) (ast:program) =
  try
    let fns=List.filter_map(function Function f->Some f|_->None)ast.declarations in
    let at=match fns with f::_->f.at|[]->{Cabol_backend.Diagnostic.filename;line_start=1;line_end=1;col_start=0;col_end=1}in
    if ast.target="cardano-uplc-v3" then List.iter(fun f->if f.library<>None then C.fail_code "FFI-E4001" f.at "foreign declarations are forbidden on cardano-uplc-v3")fns
    else C.fail_code "UPLC-E3030" at ("Unsupported("^ast.target^" code generation requires the native Foreign_ffi backend)");
    let c={C.types=List.filter_map(function Typedef(n,t,_)->Some(n,t)|_->None)ast.declarations;
      enums=List.filter_map(function Enum(n,vs,_)->Some(n,vs)|_->None)ast.declarations;serial=0;functions=M.empty}in
    let names=List.map fst c.types @ List.map fst c.enums in
    if List.length names<>List.length(List.sort_uniq String.compare names)then fail at "duplicate type declaration";
    List.iter(function Typedef(_,t,at)->ignore(C.resolve c at t)|_->())ast.declarations;
    let globals=List.fold_left(fun env->function
      | Enum(_,es,at)->List.fold_left(fun env(n,z)->if M.mem n env.C.vars then fail at "duplicate enumerator";C.bind env n C.Int (I.EInt(z,at))false)env es
      | Global(t,n,e,at)->if M.mem n env.C.vars then fail at "duplicate global constant";
          let t=C.resolve c at t in
          let ir=if C.integer t then (try I.EInt(integer_constant t (const_int c env e),at)with C.Fail _->C.initialize c env at t e) else C.initialize c env at t e in
          C.bind env n t ir false
      | _ -> env)C.empty_env ast.declarations in
    let entries=List.filter(fun f->f.purpose<>None)fns in
    let entry=match entries with [f]->f|_->fail at "exactly one [[plutus::validator(purpose)]] function is required"in
    let entry_purpose=purpose entry.at (Option.get entry.purpose)in
    List.iter(fun f->
      if M.mem f.name c.functions || M.mem f.name globals.C.vars then fail f.at ("duplicate function "^f.name);
      let params=List.map(fun(n,t)->n,C.resolve c f.at t)f.params in
      if List.length params<>List.length(List.sort_uniq String.compare(List.map fst params))then fail f.at "duplicate parameter name";
      c.functions<-M.add f.name {C.params;result=C.resolve c f.at f.result;ir_name=C.fresh c f.name}c.functions)fns;
    let lower_fn f env return =
      let sig_=M.find f.name c.functions in
      let body=match f.body with Some b->b|None->fail f.at "function declaration needs a definition"in
      check_scope c (List.map fst f.params)body;
      let flow={result=sig_.result;return;break=None;continue=None}in
      stmt c flow env body (fun env->if sig_.result=C.Unit then return env (I.EUnit f.at) else fail f.at "non-void function may reach its end without returning")in
    let helpers=List.filter(fun f->f.purpose=None)fns |> List.map(fun f->
      let sig_=M.find f.name c.functions in
      let params=List.map(fun(n,t)->n,C.fresh c n,t)sig_.params in
      let env=List.fold_left(fun env(n,v,t)->C.bind env n t (I.EVar(v,f.at))(match t with C.View _|C.Const _->false|_->true))globals params in
      {I.fn_name=sig_.ir_name;fn_params=List.map(fun(_,n,t)->n,C.ir_ty t)params;fn_return=C.ir_ty sig_.result;fn_body=lower_fn f env (fun _ e->e);fn_span=f.at})in
    let sig_=M.find entry.name c.functions in
    if sig_.result<>C.Bool then fail entry.at "validator must return bool";
    let params=match sig_.params with
      | (_,C.View C.Context)::rest->rest
      | _->fail entry.at "validator first parameter must be const ScriptContext *"in
    let expected=if entry_purpose=SC.Spending then 2 else 1 in
    if List.length params<>expected then fail entry.at "spending validators take context, datum, redeemer; other purposes take context, redeemer";
    let env=C.bind globals (fst(List.hd sig_.params))(C.View C.Context)(I.EScriptContext entry.at)false in
    let bindings=List.mapi(fun i(n,t)->
      let ir=if entry_purpose=SC.Spending && i=0 then I.EDatum(C.ir_ty t,entry.at)else I.ERedeemer(C.ir_ty t,entry.at)in
      let ir=match C.base t with C.UInt w->C.width_guard c entry.at w ir|_->ir in
      n,C.fresh c n,t,ir)params in
    let env=List.fold_left(fun env(n,v,t,_)->C.bind env n t (I.EVar(v,entry.at))(match t with C.View _|C.Const _->false|_->true))env bindings in
    let body=lower_fn entry env(fun _ e->I.ERequire(e,entry.at))in
    let body=List.fold_right(fun(source,n,t,ir)body->if !((C.lookup env entry.at source).used) then I.ELet(n,C.ir_ty t,ir,body,entry.at) else body)bindings body in
    let program={I.prog_name=entry.name;purpose=Some entry_purpose;script_params=[];check_policy;source_path=filename;fns=helpers;body}in
    (match I.validate program with Ok()->Ok program|Error(d::_)->Error d|Error[]->assert false)
  with C.Fail d -> Error d
