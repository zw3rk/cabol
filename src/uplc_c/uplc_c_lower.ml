(* Lexical C locals become SSA bindings. Structural loops carry an explicit
   state record, including break/return control, through the shared IR. *)
open Uplc_c_ast
module C = Uplc_c_check
module I = Cabol_backend.Cardano_ir
module M = C.M
module SC = Cabol_kernel.Script_context
module D = Cabol_backend.Diagnostic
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
(* Whether [s] breaks/continues/returns out of the enclosing loop:
   switch-local breaks and nested-loop break/continue do not count,
   but returns at any depth do. *)
let rec stmt_has_loop_control break_counts continue_counts (s:stmt) =
  match s.stmt with
  | Break -> break_counts
  | Continue -> continue_counts
  | Return _ -> true
  | Block ss -> List.exists (stmt_has_loop_control break_counts continue_counts) ss
  | If(_,a,b) -> stmt_has_loop_control break_counts continue_counts a
      || (match b with None->false|Some b->stmt_has_loop_control break_counts continue_counts b)
  | Switch(_,arms) -> List.exists(fun(_,ss)->List.exists(stmt_has_loop_control false continue_counts)ss)arms
  | For(_,_,_,b) -> stmt_has_loop_control false false b
  | _ -> false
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
     more user code. Range folds use the substrate's explicit stop predicate.
     Loops whose body never breaks/continues/returns take a simple fold
     whose accumulator is just the modified locals (scalar for a single
     local, unit for none) with no control record or stopped check. *)
  let simple=not(stmt_has_loop_control true true body)in
  let fields=List.map(fun n->n,(C.lookup outer at n).ty)mods in
  let state_ty=if simple then C.Record("loop_state",0,fields)else C.Record("loop_state",0,fields@["flow",C.Int;"return",flow.result])in
  let nf=List.length fields in
  let ir_state=if simple then (match fields with []->I.TUnit|[(_,t)]->C.ir_ty t|_->C.ir_ty state_ty)else C.ir_ty state_ty in
  let state=C.fresh c "state" and idx=C.fresh c index in
  let state_expr=I.EVar(state,at)in
  let unpack_state expr=match fields with []->[]|[(_,t)] when simple->[(List.hd mods,t,expr)]|_->List.mapi(fun i(n,t)->n,t,I.EProject(expr,i,at))fields in
  let state_env={outer with C.vars=List.fold_left(fun m(n,t,e)->M.add n {C.ty=t;current=Some e;writable=true;used=ref false}m)outer.C.vars(unpack_state state_expr)}in
  let state_env=C.bind state_env index C.Int (I.EVar(idx,at))false in
  let pack_mods env=match mods with []->I.EUnit at|[n]->(C.read env at n).ir|_->I.EMakeRecord(ir_state,List.map(fun n->(C.read env at n).ir)mods,at)in
  let pack env flag result = if simple then pack_mods env else I.EMakeRecord(ir_state,List.map(fun n->(C.read env at n).ir)mods@[C.int flag at;result],at)in
  let normal env=if simple then pack_mods env else pack env 0 (C.default at flow.result)in
  let inner=if simple then flow else {flow with return=(fun env result->pack env 2 result);break=Some(fun env->pack env 1(C.default at flow.result));continue=Some normal}in
  let stopped=I.EBinop(I.Neq,I.EProject(state_expr,nf,at),C.int 0 at,at)in
  let init_state=if simple then pack_mods outer else pack outer 0 (C.default at flow.result)in
  let lowered=match high.node with
    | Member(xs,"len") ->
        if List.mem (root xs) (assigned body) then C.fail_code "UPLC-E3015" xs.at "a structural traversal must not reassign its collection or owning record";
        if not(Z.equal(const_int c outer lo)Z.zero)then C.fail_code "UPLC-E3015" lo.at "collection traversal starts at index zero";
        let is_mint=match xs.node with Member(_,"mint")->true|_->false in
        let coll=C.expr c outer xs in
        let coll=match C.base coll.ty with
          | C.Map(key,item) -> C.value (C.List(C.Pair(key,item))) (I.EMapEntries(coll.ir,at))
          | _ -> coll in
        let elem_ty=match C.base coll.ty with C.List t->t|_->fail high.at "collection length requires a list"in
        let elem=C.fresh c "element"in
        let items={node=Member(xs,"items");at=xs.at}in
        let dec=if is_mint then Some(C.fresh c "mintdec")else None in
        let ev=match dec with Some d->C.value elem_ty(I.EVar(d,at))|None->C.value elem_ty(I.EVar(elem,at))in
        let env={state_env with C.indexes=(C.path state_env xs,C.path state_env {node=Name index;at},ev)::(C.path state_env items,C.path state_env {node=Name index;at},ev)::state_env.C.indexes}in
        let body_ir=stmt c inner env body normal in
        let body_ir=match dec with None->body_ir|Some d->I.ELet(d,C.ir_ty elem_ty,I.EUnop(I.DecodeData(C.ir_ty elem_ty),I.EVar(elem,at),at),body_ir,at)in
        let fold_coll=if is_mint then I.TxMintFlattened else I.UserList coll.ir in
        let fold_body=if simple then body_ir else I.EIf(stopped,state_expr,body_ir,at)in
        I.EFold({fold_coll;fold_acc_ty=ir_state;fold_acc_init=init_state;fold_acc=state;fold_elem=elem;fold_index=idx;fold_pred=None;fold_body},at)
    | _ ->
        let low=const_int c outer lo and hi=const_int c outer high in
        let bound=Z.max Z.one (Z.sub hi low)in
        if not(Z.fits_int bound)||Z.gt bound(Z.of_int I.max_for_range_bound)then C.fail_code "UPLC-E3015" at "static loop bound exceeds the shared termination limit";
        I.EForRange({for_lo=I.EInt(low,lo.at);for_hi=I.EInt(hi,high.at);for_bound=Z.to_int bound;for_acc_ty=ir_state;for_acc_init=init_state;for_acc=state;for_index=idx;for_stop=(if simple then None else Some stopped);for_body=stmt c inner state_env body normal},at)in
  let done_name=C.fresh c "loop_done"in let done_expr=I.EVar(done_name,at)in
  let env=List.fold_left(fun env(n,t,e)->C.bind env n t e true)outer(unpack_state done_expr) in
  if simple then I.ELet(done_name,ir_state,lowered,k env,at)
  else I.ELet(done_name,ir_state,lowered,I.EIf(I.EBinop(I.Eq,I.EProject(done_expr,nf,at),C.int 2 at,at),flow.return env (I.EProject(done_expr,nf+1,at)),k env,at),at)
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
      enums=List.filter_map(function Enum(n,vs,_)->Some(n,vs)|_->None)ast.declarations;serial=0;functions=M.empty;current_fn=None;purpose=None}in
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
    let entries=List.filter(fun f->f.purpose<>None&&f.body<>None)fns in
    let entry=match entries with [f]->f|_->fail at "exactly one [[plutus::validator(purpose)]] function is required"in
    let entry_purpose=purpose entry.at (Option.get entry.purpose)in
    c.C.purpose<-Some entry_purpose;
    (* Prototype + definition merge: a body-less declaration registers
       the signature; a later compatible definition merges into it
       (and vice versa).  Conflicting signatures and duplicate
       definitions still fail. *)
    let defined=ref[]in
    List.iter(fun f->
      if M.mem f.name globals.C.vars then fail f.at ("duplicate function "^f.name);
      let params=List.map(fun(n,t)->n,C.resolve c f.at t)f.params in
      let named=List.filter(fun(n,_)->n<>"")params in
      if List.length named<>List.length(List.sort_uniq String.compare(List.map fst named))then fail f.at "duplicate parameter name";
      let result=C.resolve c f.at f.result in
      (match M.find_opt f.name c.functions with
       | None->
           c.functions<-M.add f.name {C.params;result;ir_name=C.fresh c f.name}c.functions;
           if f.body<>None then defined:=f.name::!defined
       | Some sig_->
           if f.body<>None&&List.mem f.name !defined then fail f.at ("duplicate function definition "^f.name);
           if sig_.C.result<>result||List.map snd sig_.C.params<>List.map snd params then fail f.at ("conflicting declaration of function "^f.name);
           if f.body<>None then defined:=f.name::!defined))fns;
    let lower_fn f env return =
      let sig_=M.find f.name c.functions in
      let body=match f.body with Some b->b|None->fail f.at "function declaration needs a definition"in
      check_scope c (List.map fst f.params)body;
      let flow={result=sig_.result;return;break=None;continue=None}in
      let saved_fn=c.C.current_fn in c.C.current_fn<-Some f.name;
      Fun.protect ~finally:(fun()->c.C.current_fn<-saved_fn)
        (fun()->stmt c flow env body (fun env->if sig_.result=C.Unit then return env (I.EUnit f.at) else fail f.at "non-void function may reach its end without returning"))in
    let helpers=List.filter(fun f->f.purpose=None&&f.body<>None)fns |> List.map(fun f->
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
    let program={I.prog_name=entry.name; language_id = Some "uplc-c";purpose=Some entry_purpose;script_params=[];check_policy;source_path=filename;fns=helpers;body}in
    (match I.validate program with Ok()->Ok program
     |Error(d::_)->
         (* Wave P1: never leak internal SSA names (upc_<fn>_N) or raw
            backend purpose jargon (CIR-E-PURPOSE/EDatum). *)
         let replace_all needle repl str =
           let n=String.length needle in let h=String.length str in
           let buf=Buffer.create h and i=ref 0 in
           while !i+n<=h do
             if String.sub str !i n=needle then (Buffer.add_string buf repl;i:=!i+n)
             else (Buffer.add_char buf str.[!i];incr i)
           done; while !i<h do Buffer.add_char buf str.[!i];incr i done; Buffer.contents buf in
         let user_names=M.fold(fun user sig_ acc->(sig_.C.ir_name,user)::acc)c.C.functions [] in
         let msg=List.fold_left(fun m (ir,user)->replace_all ir ("'"^user^"'") m) d.D.message user_names in
         let msg=replace_all "EDatum" "datum access" msg in
         let msg=replace_all "EOwnTxOutRef" "own tx out ref" msg in
         let msg=replace_all "EOwnScriptHash" "own script hash" msg in
         let code=if d.D.code="CIR-E-PURPOSE" then "UPLC-E-PURPOSE" else d.D.code in
         Error {d with D.code;D.message=msg}
     |Error[]->assert false)
  with C.Fail d -> Error d

(* ---------- uplcrane FFI ([Main_zero]) lowering ----------
   Direct UPLC term lowering for [int main(void)] on uplcrane targets.
   All CIF marshaling goes through [Ffi_program] / [Foreign_ffi]; this
   section only maps C surface types/statements onto that substrate
   and evaluates statements left-to-right through strict let chains
   (effect order for ffiAlloc/ffiStore32/ffiLoad32/ffiFree). *)
module FF = Cabol_backend.Foreign_ffi
module FP = Cabol_backend.Ffi_program
module UA = Cabol_uplc.Uplc_ast

type ffi_binding = { b_fty : FF.ffi_ty; b_term : UA.term; b_fields : FF.field_spec list option }
type ffi_value = { v_fty : FF.ffi_ty; v_term : UA.term; v_fields : FF.field_spec list option }
type ffi_decl_info = { info_decl : FP.decl; info_fields : FF.field_spec list option }
type ffi_state = {
  st_typedefs : (string * Uplc_c_ast.ty) list;
  st_infos : ffi_decl_info M.t;
  st_ctx : FP.ctx;
}
type ffi_env = ffi_binding M.t

let ffi_fail at message = C.fail_code "FFI-E4002" at message
let int_term z = UA.Constant (UA.Integer z)
let zero_term = int_term Z.zero

let ite c t e =
  UA.Force (UA.Apply (UA.Apply (UA.Apply (UA.Force (UA.Builtin UA.IfThenElse), c), UA.Delay t), UA.Delay e))

let f64_bits f = int_term (Z.of_int64 (Int64.bits_of_float f))
let f32_bits f =
  (* IEEE binary64 -> binary32, round-to-nearest-even (no stdlib helper). *)
  let bits = Int64.bits_of_float f in
  let sign = Int64.shift_left (Int64.shift_right bits 63) 31 in
  let exp64 = Int64.to_int (Int64.logand (Int64.shift_right bits 52) 0x7ffL) in
  let mant64 = Int64.logand bits 0xfffffffffffffL in
  let rshift_rne m shift =
    if shift >= 64 then 0L
    else if shift <= 0 then m
    else
      let q = Int64.shift_right m shift in
      let dropped = Int64.logand m (Int64.sub (Int64.shift_left 1L shift) 1L) in
      let half = Int64.shift_left 1L (shift - 1) in
      let cmp = Int64.compare dropped half in
      if cmp > 0 || (cmp = 0 && Int64.logand q 1L = 1L) then Int64.add q 1L else q
  in
  let word =
    if exp64 = 0x7ff then
      if Int64.equal mant64 0L then Int64.logor sign 0x7f800000L
      else Int64.logor sign 0x7fc00000L
    else if exp64 = 0 then sign
    else begin
      let e = exp64 - 1023 + 127 in
      let significand = Int64.logor mant64 0x10000000000000L in
      if e >= 255 then Int64.logor sign 0x7f800000L
      else if e <= 0 then
        Int64.logor sign (rshift_rne significand (29 + (1 - e)))
      else begin
        let shifted = rshift_rne significand 29 in
        if Int64.equal shifted 0x1000000L then
          Int64.logor sign (Int64.of_int ((e + 1) lsl 23))
        else
          Int64.logor sign
            (Int64.logor (Int64.of_int (e lsl 23))
               (Int64.sub shifted 0x800000L))
      end
    end
  in
  int_term (Z.of_int64 word)

let rec record_fields typedefs seen at = function
  | Uplc_c_ast.Record (_, fields) -> fields
  | Uplc_c_ast.Const t -> record_fields typedefs seen at t
  | Uplc_c_ast.Named n ->
      if List.mem n seen then fail at ("recursive FFI struct type: " ^ n);
      (match List.assoc_opt n typedefs with
       | None -> fail at ("FFI struct type '" ^ n ^ "' has no typedef")
       | Some t -> record_fields typedefs (n :: seen) at t)
  | _ -> fail at "FFI struct-returning type must be a record"

let rec ffi_ty_of_atyp typedefs seen at = function
  | Uplc_c_ast.Const t -> ffi_ty_of_atyp typedefs seen at t
  | Uplc_c_ast.Pointer (_, t) ->
      (match t with Uplc_c_ast.Named "char" -> FF.Ffi_cstr | _ -> FF.Ffi_ptr)
  | Uplc_c_ast.Named n ->
      (match n with
       | "void" -> FF.Ffi_void
       | "bool" | "_Bool" -> FF.Ffi_bool
       | "char" | "signed char" | "int8_t" -> FF.Ffi_i8
       | "unsigned char" | "uint8_t" -> FF.Ffi_u8
       | "short" | "signed short" | "int16_t" -> FF.Ffi_i16
       | "unsigned short" | "uint16_t" -> FF.Ffi_u16
       | "int" | "signed int" | "signed" | "int32_t" -> FF.Ffi_i32
       | "unsigned int" | "unsigned" | "uint32_t" -> FF.Ffi_u32
       | "long" | "long int" | "long long" | "int64_t" | "plutus_int_t" -> FF.Ffi_i64
       | "unsigned long" | "unsigned long long" | "uint64_t" -> FF.Ffi_u64
       | "size_t" -> FF.Ffi_size_t
       | "float" -> FF.Ffi_f32
       | "double" -> FF.Ffi_f64
       | "str_t" | "bytes_t" -> FF.Ffi_cstr
       | "intptr_t" | "uintptr_t" -> FF.Ffi_ptr
       | "..." -> ffi_fail at "variadic marker is not a fixed parameter type"
       | _ ->
           if List.mem n seen then fail at ("recursive FFI type: " ^ n);
           (match List.assoc_opt n typedefs with
            | None -> ffi_fail at ("unsupported FFI type '" ^ n ^ "'")
            | Some (Uplc_c_ast.Record _ as t) ->
                let fields = record_fields typedefs [n] at t in
                FF.Ffi_struct (n, List.map (fun (_, ft) -> ffi_ty_of_atyp typedefs (n :: seen) at ft) fields)
            | Some t -> ffi_ty_of_atyp typedefs (n :: seen) at t))
  | Uplc_c_ast.Record (_, fields) ->
      FF.Ffi_struct ("", List.map (fun (_, ft) -> ffi_ty_of_atyp typedefs seen at ft) fields)
  | _ -> ffi_fail at "unsupported type in uplcrane FFI declaration"

let fields_of_atyp typedefs at ty =
  try
    Some (List.map (fun (n, ft) ->
      { FF.f_name = n; f_ty = ffi_ty_of_atyp typedefs [] at ft })
      (record_fields typedefs [] at ty))
  with C.Fail _ -> None

let fields_of_fty typedefs at = function
  | FF.Ffi_struct (name, _) when name <> "" ->
      fields_of_atyp typedefs at (Uplc_c_ast.Named name)
  | _ -> None

let ffi_builtin_of_name = function
  | "ffiAlloc" -> Some (UA.FfiAlloc, 1, FF.Ffi_ptr)
  | "ffiFree" -> Some (UA.FfiFree, 1, FF.Ffi_void)
  | "ffiStore32" -> Some (UA.FfiStore32, 3, FF.Ffi_void)
  | "ffiLoad32" -> Some (UA.FfiLoad32, 2, FF.Ffi_i32)
  | "ffiRead" -> Some (UA.FfiRead, 2, FF.Ffi_cstr)
  | "ffiWrite" -> Some (UA.FfiWrite, 2, FF.Ffi_void)
  | "ffiLoadU8" -> Some (UA.FfiLoadU8, 2, FF.Ffi_i32)
  | "ffiLoadI8" -> Some (UA.FfiLoadI8, 2, FF.Ffi_i32)
  | "ffiLoad16" -> Some (UA.FfiLoad16, 2, FF.Ffi_i32)
  | "ffiLoad64" -> Some (UA.FfiLoad64, 2, FF.Ffi_i32)
  | "ffiStore8" -> Some (UA.FfiStore8, 3, FF.Ffi_void)
  | "ffiStore16" -> Some (UA.FfiStore16, 3, FF.Ffi_void)
  | "ffiStore64" -> Some (UA.FfiStore64, 3, FF.Ffi_void)
  | _ -> None

let promoted = function
  | FF.Ffi_i8 | FF.Ffi_i16 | FF.Ffi_u16 | FF.Ffi_bool -> FF.Ffi_i32
  | FF.Ffi_f32 -> FF.Ffi_f64
  | t -> t

let not_bool c = ite c (UA.mk_bool false) (UA.mk_bool true)
let and_bool a b = ite a b (UA.mk_bool false)
let xor_bool a b = ite a (not_bool b) b

let truthy at (v : ffi_value) =
  match v.v_fty with
  | FF.Ffi_struct _ | FF.Ffi_cstr | FF.Ffi_nullable_cstr | FF.Ffi_void ->
      fail at "struct/string/void value used as a condition in uplcrane main"
  | _ ->
      not_bool (UA.apply_builtin UA.EqualsInteger [v.v_term; zero_term])

let expect_scalar at what (v : ffi_value) =
  match v.v_fty with
  | FF.Ffi_struct _ | FF.Ffi_cstr | FF.Ffi_nullable_cstr | FF.Ffi_void ->
      ffi_fail at (what ^ " requires a scalar operand in uplcrane main")
  | _ -> v.v_term

let rec ffi_eval (st : ffi_state) (env : ffi_env) (e : expr) : ffi_value =
  let at = e.at in
  match e.node with
  | Int z -> { v_fty = FF.Ffi_i64; v_term = int_term z; v_fields = None }
  | FloatLit f -> { v_fty = FF.Ffi_f64; v_term = f64_bits f; v_fields = None }
  | Bool b ->
      { v_fty = FF.Ffi_bool; v_term = int_term (Z.of_int (if b then 1 else 0)); v_fields = None }
  | String s ->
      { v_fty = FF.Ffi_cstr; v_term = UA.mk_bytestring (Bytes.of_string s); v_fields = None }
  | Name n ->
      (match M.find_opt n env with
       | Some b -> { v_fty = b.b_fty; v_term = b.b_term; v_fields = b.b_fields }
       | None -> fail at ("unknown identifier in uplcrane main: " ^ n))
  | Member (base, field) ->
      let bv = ffi_eval st env base in
      (match bv.v_fields with
       | None -> ffi_fail at ("member access on a non-struct value in uplcrane main: " ^ field)
       | Some fields ->
           let term =
             try FF.extract_field_term fields field bv.v_term
             with Invalid_argument msg -> ffi_fail base.at msg
           in
           let fty =
             match List.find_opt (fun f -> f.FF.f_name = field) fields with
             | Some f -> f.FF.f_ty
             | None -> ffi_fail at ("unknown FFI struct field: " ^ field)
           in
           { v_fty = fty; v_term = term; v_fields = fields_of_fty st.st_typedefs at fty })
  | Call (n, args) -> ffi_call st env at n args
  | Unary (op, x) ->
      (match op, x.node with
       | "-", FloatLit f -> { v_fty = FF.Ffi_f64; v_term = f64_bits (-. f); v_fields = None }
       | "-", _ ->
           let t = expect_scalar at "unary '-'" (ffi_eval st env x) in
           { v_fty = FF.Ffi_i64;
             v_term = UA.apply_builtin UA.SubtractInteger [zero_term; t]; v_fields = None }
       | "+", _ -> ffi_eval st env x
       | "!", _ ->
           let v = ffi_eval st env x in
           { v_fty = FF.Ffi_i64; v_term = ite (truthy at v) zero_term (int_term Z.one); v_fields = None }
       | _ -> fail at ("unsupported unary operator in uplcrane main: " ^ op))
  | Binary (op, a, b) -> ffi_binary st env at op a b
  | Conditional (c, a, b) ->
      let cv = ffi_eval st env c and av = ffi_eval st env a and bv = ffi_eval st env b in
      { av with v_term = ite (truthy at cv) av.v_term bv.v_term }
  | Cast (ty, x) ->
      let fty = ffi_ty_of_atyp st.st_typedefs [] at ty in
      (match x.node with
       | FloatLit f ->
           let term = match fty with
             | FF.Ffi_f32 -> f32_bits f
             | FF.Ffi_f64 -> f64_bits f
             | _ -> int_term (Z.of_int64 (Int64.of_float f)) in
           { v_fty = fty; v_term = term; v_fields = fields_of_fty st.st_typedefs at fty }
       | _ ->
           let v = ffi_eval st env x in
           { v_fty = fty; v_term = v.v_term; v_fields = fields_of_fty st.st_typedefs at fty })
  | Index _ -> fail at "subscript is unsupported in uplcrane main"
  | Init _ -> fail at "compound literals are unsupported in uplcrane main"

and ffi_binary st env at op a b =
  let va = ffi_eval st env a in
  match op with
  | "&&" ->
      let vb = ffi_eval st env b in
      { v_fty = FF.Ffi_i64;
        v_term = ite (truthy at va) (ite (truthy at vb) (int_term Z.one) zero_term) zero_term;
        v_fields = None }
  | "||" ->
      let vb = ffi_eval st env b in
      { v_fty = FF.Ffi_i64;
        v_term = ite (truthy at va) (int_term Z.one) (ite (truthy at vb) (int_term Z.one) zero_term);
        v_fields = None }
  | ("+" | "-" | "*" | "/" | "%") as bop ->
      let vb = ffi_eval st env b in
      let x = expect_scalar at "arithmetic" va and y = expect_scalar at "arithmetic" vb in
      let term =
        match bop with
        | "+" -> UA.apply_builtin UA.AddInteger [x; y]
        | "-" -> UA.apply_builtin UA.SubtractInteger [x; y]
        | "*" -> UA.apply_builtin UA.MultiplyInteger [x; y]
        | "/" ->
            (* Plutus DivideInteger floors; C truncates toward zero. *)
            let q = UA.apply_builtin UA.DivideInteger [x; y] in
            let r = UA.apply_builtin UA.RemainderInteger [x; y] in
            let adjust =
              and_bool
                (not_bool (UA.apply_builtin UA.EqualsInteger [r; zero_term]))
                (xor_bool
                   (UA.apply_builtin UA.LessThanInteger [x; zero_term])
                   (UA.apply_builtin UA.LessThanInteger [y; zero_term]))
            in
            ite adjust (UA.apply_builtin UA.AddInteger [q; int_term Z.one]) q
        | _ ->
            let q = ffi_binary st env at "/" a b in
            UA.apply_builtin UA.SubtractInteger
              [x; UA.apply_builtin UA.MultiplyInteger [q.v_term; y]]
      in
      { v_fty = FF.Ffi_i64; v_term = term; v_fields = None }
  | ("==" | "!=" | "<" | "<=" | ">" | ">=") ->
      let vb = ffi_eval st env b in
      let x = expect_scalar at "comparison" va and y = expect_scalar at "comparison" vb in
      let cond =
        match op with
        | "==" -> UA.apply_builtin UA.EqualsInteger [x; y]
        | "!=" -> not_bool (UA.apply_builtin UA.EqualsInteger [x; y])
        | "<" -> UA.apply_builtin UA.LessThanInteger [x; y]
        | "<=" -> UA.apply_builtin UA.LessThanEqualsInteger [x; y]
        | ">" -> UA.apply_builtin UA.LessThanInteger [y; x]
        | _ -> UA.apply_builtin UA.LessThanEqualsInteger [y; x]
      in
      { v_fty = FF.Ffi_i64; v_term = ite cond (int_term Z.one) zero_term; v_fields = None }
  | _ -> fail at ("unsupported binary operator in uplcrane main: " ^ op)

and ffi_call st env at n args =
  match M.find_opt n st.st_infos with
  | Some info ->
      let d = info.info_decl in
      let cif = d.FP.d_cif in
      if (not cif.FF.cif_variadic) && List.length args <> List.length cif.FF.cif_args then
        fail at ("wrong argument count for extern " ^ n);
      if cif.FF.cif_variadic && List.length args < cif.FF.cif_fixed then
        fail at ("too few arguments for variadic extern " ^ n);
      let fixed_tys, extra_args =
        if cif.FF.cif_variadic then
          List.take cif.FF.cif_fixed cif.FF.cif_args, List.drop cif.FF.cif_fixed args
        else cif.FF.cif_args, []
      in
      let fixed_args = List.take (List.length fixed_tys) args in
      let data_of_arg param_fty arg =
        match arg.node, param_fty with
        | FloatLit f, FF.Ffi_f32 -> FP.data_arg param_fty (f32_bits f)
        | _ -> FP.data_arg param_fty (ffi_eval st env arg).v_term
      in
      let fixed_data = List.map2 data_of_arg fixed_tys fixed_args in
      let extra_data, extra_tys =
        List.fold_right (fun arg (datas, tys) ->
          let v = ffi_eval st env arg in
          let t = promoted v.v_fty in
          (FP.data_arg t v.v_term :: datas, t :: tys)) extra_args ([], [])
      in
      let call_decl =
        if cif.FF.cif_variadic then
          { d with FP.d_cif =
              { cif with FF.cif_args = fixed_tys @ extra_tys } }
        else d
      in
      let term = FP.call st.st_ctx call_decl (fixed_data @ extra_data) in
      { v_fty = cif.FF.cif_ret; v_term = term; v_fields = info.info_fields }
  | None ->
      (match ffi_builtin_of_name n with
       | Some (builtin, arity, ret_fty) ->
           if List.length args <> arity then
             fail at ("wrong argument count for intrinsic " ^ n);
           let terms = List.map (fun a -> (ffi_eval st env a).v_term) args in
           { v_fty = ret_fty; v_term = UA.apply_builtin builtin terms; v_fields = None }
       | None ->
           fail at ("unknown function in uplcrane main: " ^ n
             ^ " (only declared externs and uplcrane intrinsics are callable)"))

let let_bind name value body = UA.Apply (UA.Lambda (name, body), value)

let ffi_default_term _at (_st : ffi_state) fty =
  match fty with
  | FF.Ffi_void -> UA.mk_unit
  | FF.Ffi_cstr | FF.Ffi_nullable_cstr | FF.Ffi_struct _ -> FP.data_bytes_term (UA.mk_bytestring Bytes.empty)
  | _ -> zero_term

let rec ffi_stmts (st : ffi_state) (env : ffi_env) (ss : stmt list) (k : ffi_env -> UA.term) : UA.term =
  match ss with
  | [] -> k env
  | s :: rest -> ffi_stmt st env s (fun env -> ffi_stmts st env rest k)

and ffi_stmt (st : ffi_state) (env : ffi_env) (s : stmt) (k : ffi_env -> UA.term) : UA.term =
  let at = s.at in
  match s.stmt with
  | Block ss ->
      let names = List.filter_map (fun s -> match s.stmt with Decl (_, _, n, _) -> Some n | _ -> None) ss in
      ffi_stmts st env ss (fun inner ->
        let restored =
          List.fold_left (fun m n ->
            match M.find_opt n env with
            | Some b -> M.add n b m
            | None -> M.remove n m) inner names
        in
        k restored)
  | Decl (ty, _, n, init) ->
      let fty = ffi_ty_of_atyp st.st_typedefs [] at ty in
      let fields = fields_of_fty st.st_typedefs at fty in
      (match init, fty with
       | None, _ ->
           let fresh = UA.fresh_name ("ffi_" ^ n) in
           let binding = { b_fty = fty; b_term = UA.Var fresh; b_fields = fields } in
           let_bind fresh (ffi_default_term at st fty) (k (M.add n binding env))
       | Some e, FF.Ffi_f32 when (match e.node with FloatLit _ -> true | _ -> false) ->
           let f = match e.node with FloatLit f -> f | _ -> assert false in
           let fresh = UA.fresh_name ("ffi_" ^ n) in
           let binding = { b_fty = fty; b_term = UA.Var fresh; b_fields = fields } in
           let_bind fresh (f32_bits f) (k (M.add n binding env))
       | Some e, _ ->
           let v = ffi_eval st env e in
           let fresh = UA.fresh_name ("ffi_" ^ n) in
           let binding =
             { b_fty = fty; b_term = UA.Var fresh;
               b_fields = (match v.v_fields with Some _ -> v.v_fields | None -> fields) } in
           let_bind fresh v.v_term (k (M.add n binding env)))
  | Assign (lhs, op, rhs) ->
      let name, field_root =
        match lhs.node with
        | Name n -> n, None
        | Member _ -> ffi_fail at "struct field assignment is unsupported in uplcrane main"
        | _ -> fail at "assignment needs a local variable in uplcrane main"
      in
      let _ = field_root in
      (match M.find_opt name env with
       | None -> fail at ("unknown identifier in uplcrane main: " ^ name)
       | Some old ->
           let rhs_expr =
             if op = "=" then rhs
             else
               let bop = String.sub op 0 (String.length op - 1) in
               { node = Binary (bop, lhs, rhs); at }
           in
           let v = ffi_eval st env rhs_expr in
           let fresh = UA.fresh_name ("ffi_" ^ name) in
           let binding =
             { b_fty = old.b_fty; b_term = UA.Var fresh;
               b_fields = (match v.v_fields with Some _ -> v.v_fields | None -> old.b_fields) }
           in
           let_bind fresh v.v_term (k (M.add name binding env)))
  | Expr e ->
      let v = ffi_eval st env e in
      let fresh = UA.fresh_name "ffi_discard" in
      let_bind fresh v.v_term (k env)
  | If (test, yes, no) ->
      let v = ffi_eval st env test in
      ite (truthy at v)
        (ffi_stmt st env yes k)
        (match no with None -> k env | Some s2 -> ffi_stmt st env s2 k)
  | Return e ->
      (match e with
       | None -> UA.mk_unit
       | Some e -> (ffi_eval st env e).v_term)
  | Break | Continue ->
      C.fail_code "UPLC-E3015" at "break/continue are unsupported in uplcrane main"
  | Switch _ | For _ ->
      C.fail_code "UPLC-E3015" at "switch/for statements are unsupported in uplcrane main"

let compile_ffi_program ~filename ~target ~(config : Cabol_backend.Backend_config.t)
    (ast : program) : Cabol_backend.Compile.compile_outcome =
  let at0 =
    { Cabol_backend.Diagnostic.filename; line_start = 1; line_end = 1; col_start = 0; col_end = 0 }
  in
  let diag3030 at message =
    Cabol_backend.Diagnostic.error ~code:"UPLC-E3030" ~message
      ~primary:at ~language_id:"uplc-c" ()
  in
  let no_main () =
    FP.outcome_error
      [diag3030 at0
         "uplcrane targets require an `int main(void)` entry point (Main_zero); validator purposes compile to cardano-uplc-v3"]
  in
  try
    let fns = List.filter_map (function Function f -> Some f | _ -> None) ast.declarations in
    let typedefs =
      List.filter_map (function Typedef (n, t, _) -> Some (n, t) | _ -> None) ast.declarations
    in
    if List.exists (fun f -> f.purpose <> None) fns then no_main ()
    else
      match List.find_opt (fun f -> f.name = "main" && f.body <> None && f.library = None) fns with
      | None -> no_main ()
      | Some main ->
          if main.params <> [] then
            FP.outcome_error
              [diag3030 main.at
                 "uplcrane `main` must take no parameters: int main(void)"]
          else begin
            let extern_fns =
              List.filter (fun f -> f.library <> None && f.body = None) fns
            in
            let build_decl f =
              let params = f.params in
              let variadic_idx =
                let rec find i = function
                  | [] -> None
                  | (_, Uplc_c_ast.Named "...") :: _ -> Some i
                  | _ :: rest -> find (i + 1) rest
                in
                find 0 params
              in
              let fixed_params =
                match variadic_idx with
                | None -> params
                | Some i -> List.take i params
              in
              let arg_tys =
                List.map (fun (_, ty) -> ffi_ty_of_atyp typedefs [] f.at ty) fixed_params
              in
              let ret_fty = ffi_ty_of_atyp typedefs [] f.at f.result in
              let decl : FP.decl =
                { FP.d_name = f.name; d_lib = Option.value f.library ~default:"";
                  d_symbol = f.name;
                  d_cif =
                    { FF.cif_args = arg_tys;
                      cif_fixed = List.length arg_tys;
                      cif_variadic = variadic_idx <> None;
                      cif_ret = ret_fty } }
              in
              let info_fields = fields_of_atyp typedefs f.at f.result in
              { info_decl = decl; info_fields }
            in
            let pairs : (fn * ffi_decl_info) list =
              List.map (fun f -> (f, build_decl f)) extern_fns in
            let infos = List.map snd pairs in
            let decls = List.map (fun i -> i.info_decl) infos in
            let check_result =
              List.fold_left (fun acc ((f : fn), (info : ffi_decl_info)) ->
                match acc with
                | Error _ -> acc
                | Ok () ->
                    FP.check_decl ~language_id:"uplc-c" ~filename
                      ~line:f.at.line_start target info.info_decl) (Ok ()) pairs
            in
            (match check_result with
             | Error d -> FP.outcome_error [d]
             | Ok () ->
                 let fp_ctx = FP.make_ctx decls in
                 let infos_map =
                   List.fold_left (fun m i -> M.add i.info_decl.FP.d_name i m) M.empty infos
                 in
                 let st = { st_typedefs = typedefs; st_infos = infos_map; st_ctx = fp_ctx } in
                 let body = Option.get main.body in
                 let term =
                   ffi_stmts st M.empty [body] (fun _ -> zero_term)
                 in
                 FP.finish ~config ~target ~language_id:"uplc-c" fp_ctx term)
          end
  with C.Fail d -> FP.outcome_error [d]
