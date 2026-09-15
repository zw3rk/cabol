open Parsetree
open Asttypes
open Wire
type binder = { path:Wire.node_path; name:string; namespace:Wire.namespace; role:string; span:Location.t }
let concat_mapi f xs = List.concat (List.mapi f xs)
let add path role ns l acc = {path;name=l.txt;namespace=ns;role;span=l.loc}::acc
let rec collect_payload path payload = match payload with
  | PStr s -> concat_mapi (fun i x -> collect_structure (path@[Wire.Element("payload_structure",i)]) x) s
  | PSig s -> concat_mapi (fun i x -> collect_signature (path@[Wire.Element("payload_signature",i)]) x) s
  | PTyp t -> collect_type (path@[Wire.Field "payload_type"]) t
  | PPat (q,e) -> collect (path@[Wire.Field "payload_pattern"]) q @ (match e with None->[]|Some e->collect_expr (path@[Wire.Field "payload_guard"]) e)
and collect_attrs path attrs = concat_mapi (fun i a -> collect_payload (path@[Wire.Element("attribute",i);Wire.Field "payload"]) a.attr_payload) attrs
and collect_type path t = let here=path in let sub e = collect_type (here@[e]) in match t.ptyp_desc with
  | Ptyp_any|Ptyp_var _ -> []
  | Ptyp_arrow(_,a,b)->sub(Field "left") a @ sub(Field "right") b
  | Ptyp_tuple xs|Ptyp_constr(_,xs)|Ptyp_class(_,xs)->concat_mapi(fun i x->sub(Element("argument",i)) x)xs
  | Ptyp_object(fs,_)->concat_mapi(fun i f->match f.pof_desc with Otag(_,t)->sub(Element("field",i))t|Oinherit t->sub(Element("field",i))t)fs
  | Ptyp_alias(t,_)->sub(Field "type") t
  | Ptyp_variant(rows,_,_)->concat_mapi(fun i r->match r.prf_desc with Rtag(_,_,ts)->concat_mapi(fun j t->sub(Element("row_type",i*100000+j))t)ts|Rinherit t->sub(Element("row_type",i))t)rows
  | Ptyp_poly(_,t)->sub(Field "body") t
  | Ptyp_package(_,xs)->concat_mapi(fun i (_,t)->sub(Element("package_type",i))t)xs
  | Ptyp_open(_,t)->sub(Field "body") t
  | Ptyp_extension (_,p)->collect_payload (here@[Field "extension_payload"]) p
and collect_expr path e = let here=path in let sub edge x=collect_expr(here@[edge])x in match e.pexp_desc with
  | Pexp_ident _|Pexp_constant _|Pexp_unreachable|Pexp_new _|Pexp_extension _ -> (match e.pexp_desc with Pexp_extension(_,p)->collect_payload(here@[Field "extension_payload"])p|_->[])
  | Pexp_let(_,bs,b)->concat_mapi(fun i v->collect(here@[Element("binding",i);Field "pattern"])v.pvb_pat @ collect_expr(here@[Element("binding",i);Field "rhs"])v.pvb_expr)bs @ sub(Field "body")b
  | Pexp_function(ps,c,b)->concat_mapi(fun i p->match p.pparam_desc with Pparam_val(_,d,pat)->(match d with None->[]|Some x->sub(Element("parameter_default",i))x)@collect(here@[Element("parameter",i);Field "pattern"])pat|Pparam_newtype l->[ {path=here@[Element("parameter",i)];name=l.txt;namespace=Type;role="newtype";span=l.loc}])ps @ (match c with None->[]|Some(Pconstraint t|Pcoerce(_,t))->collect_type(here@[Field "constraint"])t) @ (match b with Pfunction_body x->sub(Field "body")x|Pfunction_cases(cs,_,_)->concat_mapi(fun i c->collect(here@[Element("case",i);Field "pattern"])c.pc_lhs @ (match c.pc_guard with None->[]|Some x->sub(Element("case_guard",i))x) @ sub(Element("case_rhs",i))c.pc_rhs)cs)
  | Pexp_apply(f,args)->sub(Field "callee")f @ concat_mapi(fun i (_,x)->sub(Element("argument",i))x)args
  | Pexp_match(x,cs)|Pexp_try(x,cs)->sub(Field "scrutinee")x @ concat_mapi(fun i c->collect(here@[Element("case",i);Field "pattern"])c.pc_lhs @ (match c.pc_guard with None->[]|Some x->sub(Element("case_guard",i))x) @ sub(Element("case_rhs",i))c.pc_rhs)cs
  | Pexp_tuple xs|Pexp_array xs->concat_mapi(fun i x->sub(Element("element",i))x)xs
  | Pexp_construct(_,x)|Pexp_variant(_,x)->(match x with None->[]|Some x->sub(Field "argument")x)
  | Pexp_record(fs,x)->(match x with None->[]|Some x->sub(Field "base")x) @ concat_mapi(fun i (_,x)->sub(Element("field",i))x)fs
  | Pexp_field(x,_)|Pexp_send(x,_)|Pexp_constraint(x,_)|Pexp_assert x|Pexp_lazy x->sub(Field "expression")x
  | Pexp_setfield(a,_,b)->sub(Field "object")a @ sub(Field "value")b
  | Pexp_ifthenelse(a,b,c)->sub(Field "condition")a@sub(Field "then")b@(match c with None->[]|Some x->sub(Field "else")x)
  | Pexp_sequence(a,b)->sub(Field "left")a@sub(Field "right")b
  | Pexp_while(a,b)->sub(Field "condition")a@sub(Field "body")b
  | Pexp_for(p,a,b,_,body)->collect(here@[Field "pattern"])p@sub(Field "start")a@sub(Field "stop")b@sub(Field "body")body
  | Pexp_coerce(a,b,c)->sub(Field "expression")a@(match b with None->[]|Some x->collect_type(here@[Field "from"])x)@collect_type(here@[Field "to"])c
  | Pexp_setinstvar(_,x)->sub(Field "value")x
  | Pexp_override xs->concat_mapi(fun i (_,x)->sub(Element("field",i))x)xs
  | Pexp_letmodule(_,m,x)->collect_module(here@[Field "module"])m@sub(Field "body")x
  | Pexp_letexception(ex,x)->collect_extension_constructor(here@[Field "exception"])ex@sub(Field "body")x
  | Pexp_poly(x,t)->sub(Field "expression")x@(match t with None->[]|Some t->collect_type(here@[Field "type"])t)
  | Pexp_object o->collect_pattern(here@[Field "self"])o.pcstr_self @ concat_mapi(fun i f->collect_class_field(here@[Element("field",i)])f)o.pcstr_fields
  | Pexp_newtype(l,x)->[{path=here@[Field "type"];name=l.txt;namespace=Type;role="newtype";span=l.loc}]@sub(Field "body")x
  | Pexp_pack m->collect_module(here@[Field "module"])m
  | Pexp_open(o,x)->collect_module(here@[Field "open"])o.popen_expr@sub(Field "body")x
  | Pexp_letop l->collect(here@[Field "operator_pattern"])l.let_.pbop_pat@sub(Field "operator_rhs")l.let_.pbop_exp@concat_mapi(fun i o->collect(here@[Element("and_operator",i);Field "pattern"])o.pbop_pat@sub(Element("and_operator_rhs",i))o.pbop_exp)l.ands@sub(Field "body")l.body
and collect_pattern path p = collect path p
and collect_module path m = match m.pmod_desc with
  | Pmod_ident _|Pmod_extension _->(match m.pmod_desc with Pmod_extension(_,p)->collect_payload(path@[Field "extension_payload"])p|_->[])
  | Pmod_structure s->concat_mapi(fun i x->collect_structure(path@[Element("structure",i)])x)s
  | Pmod_functor(_,m)->collect_module(path@[Field "body"])m
  | Pmod_apply(a,b)->collect_module(path@[Field "functor"])a@collect_module(path@[Field "argument"])b
  | Pmod_apply_unit m->collect_module(path@[Field "functor"])m
  | Pmod_constraint(m,t)->collect_module(path@[Field "module"])m@collect_module_type(path@[Field "constraint"])t
  | Pmod_unpack e->collect_expr(path@[Field "expression"])e
and collect_module_type path m = match m.pmty_desc with
 | Pmty_ident _|Pmty_extension _|Pmty_alias _->(match m.pmty_desc with Pmty_extension(_,p)->collect_payload(path@[Field "extension_payload"])p|_->[])
 | Pmty_signature s->concat_mapi(fun i x->collect_signature(path@[Element("signature",i)])x)s
 | Pmty_functor(p,m)->(match p with Unit->[]|Named(_,m)->collect_module_type(path@[Field "parameter"])m)@collect_module_type(path@[Field "body"])m
  | Pmty_with(m,cs)->collect_module_type(path@[Field "module"])m@concat_mapi(fun i c->match c with Pwith_type _|Pwith_typesubst _->[]|Pwith_modtype(_,t)|Pwith_modtypesubst(_,t)->collect_module_type(path@[Element("constraint",i)])t|_->[])cs
 | Pmty_typeof m->collect_module(path@[Field "module"])m
and collect_extension_constructor path x = match x.pext_kind with Pext_decl(_,args,r)->collect_constructor_args(path@[Field "arguments"])args@(match r with None->[]|Some t->collect_type(path@[Field "result"])t)|Pext_rebind _->[]
and collect_constructor_args path = function Pcstr_tuple ts->concat_mapi(fun i t->collect_type(path@[Element("argument",i)])t)ts|Pcstr_record ls->concat_mapi(fun i l->collect_type(path@[Element("field",i)])l.pld_type)ls
and collect_class_field path f = match f.pcf_desc with Pcf_inherit(_,c,_)->collect_class(path@[Field "class"])c|Pcf_val(_,_,k)|Pcf_method(_,_,k)->(match k with Cfk_virtual t->collect_type(path@[Field "type"])t|Cfk_concrete(_,e)->collect_expr(path@[Field "expression"])e)|Pcf_constraint(a,b)->collect_type(path@[Field "left"])a@collect_type(path@[Field "right"])b|Pcf_initializer e->collect_expr(path@[Field "initializer"])e|Pcf_attribute a->collect_payload(path@[Field "attribute_payload"])a.attr_payload|Pcf_extension(_,p)->collect_payload(path@[Field "extension_payload"])p
and collect_class path c = match c.pcl_desc with Pcl_constr(_,ts)->concat_mapi(fun i t->collect_type(path@[Element("argument",i)])t)ts|Pcl_structure s->collect_pattern(path@[Field "self"])s.pcstr_self@concat_mapi(fun i f->collect_class_field(path@[Element("field",i)])f)s.pcstr_fields|Pcl_fun(_,d,p,c)->(match d with None->[]|Some e->collect_expr(path@[Field "default"])e)@collect_pattern(path@[Field "pattern"])p@collect_class(path@[Field "body"])c|Pcl_apply(c,xs)->collect_class(path@[Field "callee"])c@concat_mapi(fun i (_,e)->collect_expr(path@[Element("argument",i)])e)xs|Pcl_let(_,bs,c)->concat_mapi(fun i b->collect_pattern(path@[Element("binding",i);Field "pattern"])b.pvb_pat@collect_expr(path@[Element("binding",i);Field "rhs"])b.pvb_expr)bs@collect_class(path@[Field "body"])c|Pcl_constraint(c,t)->collect_class(path@[Field "class"])c@collect_class_type(path@[Field "type"])t|Pcl_extension(_,p)->collect_payload(path@[Field "extension_payload"])p|Pcl_open(_,c)->collect_class(path@[Field "body"])c
and collect_class_type path c = match c.pcty_desc with Pcty_constr(_,ts)->concat_mapi(fun i t->collect_type(path@[Element("argument",i)])t)ts|Pcty_signature s->collect_type(path@[Field "self"])s.pcsig_self@concat_mapi(fun i f->match f.pctf_desc with Pctf_inherit c->collect_class_type(path@[Element("field",i)])c|Pctf_val(_,_,_,t)|Pctf_method(_,_,_,t)->collect_type(path@[Element("field",i)])t|Pctf_constraint(a,b)->collect_type(path@[Element("field",i);Field "left"])a@collect_type(path@[Element("field",i);Field "right"])b|Pctf_attribute a->collect_payload(path@[Element("field",i);Field "attribute_payload"])a.attr_payload|Pctf_extension(_,p)->collect_payload(path@[Element("field",i);Field "extension_payload"])p)s.pcsig_fields
| Pcty_arrow(_,a,b)->collect_type(path@[Field "argument"])a@collect_class_type(path@[Field "result"])b|Pcty_extension(_,p)->collect_payload(path@[Field "extension_payload"])p|Pcty_open(_,c)->collect_class_type(path@[Field "body"])c
and collect_structure path x = match x.pstr_desc with Pstr_eval(e,_)->collect_expr(path@[Field "expression"])e|Pstr_value(_,bs)->concat_mapi(fun i b->collect_pattern(path@[Element("binding",i);Field "pattern"])b.pvb_pat@collect_expr(path@[Element("binding",i);Field "rhs"])b.pvb_expr)bs|Pstr_primitive v->collect_value(path@[Field "value"])v|Pstr_type(_,ts)->concat_mapi(fun i t->collect_type_decl(path@[Element("type",i)])t)ts|Pstr_typext x->collect_typext path x|Pstr_exception x->collect_type_exception path x|Pstr_module m->collect_module_binding path m|Pstr_recmodule ms->concat_mapi(fun i m->collect_module_binding(path@[Element("module",i)])m)ms|Pstr_modtype m->collect_module_type_decl path m|Pstr_open o->collect_module(path@[Field "open"])o.popen_expr|Pstr_class cs->concat_mapi(fun i c->collect_class(path@[Element("class",i)])c.pci_expr)cs|Pstr_class_type cs->concat_mapi(fun i c->collect_class_type_decl(path@[Element("class_type",i)])c)cs|Pstr_include i->collect_module(path@[Field "include"])i.pincl_mod|Pstr_attribute a->collect_payload(path@[Field "attribute_payload"])a.attr_payload|Pstr_extension(_,p)->collect_attrs path p
and collect_signature path x = match x.psig_desc with Psig_value v->collect_value(path@[Field "value"])v|Psig_type(_,ts)|Psig_typesubst ts->concat_mapi(fun i t->collect_type_decl(path@[Element("type",i)])t)ts|Psig_typext x->collect_typext path x|Psig_exception x->collect_type_exception path x|Psig_module m->collect_module_type(path@[Field "module_type"])m.pmd_type|Psig_modsubst _->[]|Psig_recmodule ms->concat_mapi(fun i m->collect_module_type(path@[Element("module",i)])m.pmd_type)ms|Psig_modtype m->(match m.pmtd_type with None->[]|Some t->collect_module_type(path@[Field "module_type"])t)|Psig_modtypesubst m->(match m.pmtd_type with None->[]|Some t->collect_module_type(path@[Field "module_type"])t)|Psig_open _|Psig_include _->[]|Psig_class cs->concat_mapi(fun i c->collect_class_type(path@[Element("class",i)])c.pci_expr)cs|Psig_class_type cs->concat_mapi(fun i c->collect_class_type_decl(path@[Element("class_type",i)])c)cs|Psig_attribute a->collect_payload(path@[Field "attribute_payload"])a.attr_payload|Psig_extension(_,p)->collect_attrs path p
and collect_value path v = collect_type(path@[Field "type"])v.pval_type
and collect_type_decl path t = List.concat_map(fun (x,_)->collect_type(path@[Field "parameter"])x)t.ptype_params @ (match t.ptype_kind with Ptype_abstract|Ptype_open->[]|Ptype_variant cs->concat_mapi(fun i c->collect_constructor(path@[Element("constructor",i)])c)cs|Ptype_record ls->concat_mapi(fun i l->collect_type(path@[Element("label",i)])l.pld_type)ls) @ (match t.ptype_manifest with None->[]|Some t->collect_type(path@[Field "manifest"])t)
and collect_constructor path c = List.concat_map(fun v->[{path=path;name=v.txt;namespace=Type;role="existential";span=v.loc}])c.pcd_vars @ collect_constructor_args(path@[Field "arguments"])c.pcd_args @ (match c.pcd_res with None->[]|Some t->collect_type(path@[Field "result"])t)
and collect_typext path x = concat_mapi(fun i c->collect_extension_constructor(path@[Element("constructor",i)])c)x.ptyext_constructors
and collect_type_exception path x = collect_extension_constructor(path@[Field "constructor"])x.ptyexn_constructor
and collect_module_binding path m = collect_module(path@[Field "module"])m.pmb_expr
and collect_module_type_decl path m = match m.pmtd_type with None->[]|Some t->collect_module_type(path@[Field "module_type"])t
and collect_class_type_decl path c = collect_class_type path c.pci_expr
and collect (path:Wire.node_path) (p:pattern) =
  let here=path in
  let children = match p.ppat_desc with
  | Ppat_any|Ppat_var _|Ppat_constant _|Ppat_interval _|Ppat_type _|Ppat_unpack _->[]
  | Ppat_alias(p,_)->collect (here@[Wire.Field "pattern"]) p
  | Ppat_tuple ps|Ppat_array ps->concat_mapi(fun i p->collect(here@[Wire.Element("element",i)])p)ps
  | Ppat_construct(_,x)->(match x with None->[]|Some(vars,p)->List.mapi(fun i l->{path=here@[Wire.Element("existential",i)];name=l.txt;namespace=Type;role="existential";span=l.loc})vars @ collect(here@[Wire.Field "argument"])p)
  | Ppat_variant(_,x)->(match x with None->[]|Some p->collect(here@[Wire.Field "argument"])p)
  | Ppat_record(fs,_)->concat_mapi(fun i (_,p)->collect(here@[Wire.Element("field",i)])p)fs
  | Ppat_or(a,b)->collect(here@[Wire.Field "left"])a@collect(here@[Wire.Field "right"])b
  | Ppat_constraint(p,t)->collect(here@[Wire.Field "pattern"])p@collect_type(here@[Wire.Field "type"])t
  | Ppat_lazy p|Ppat_exception p->collect(here@[Wire.Field "pattern"])p
  | Ppat_effect(a,b)->collect(here@[Wire.Field "operation"])a@collect(here@[Wire.Field "continuation"])b
  | Ppat_extension(_,p)->collect_payload(here@[Wire.Field "extension_payload"])p
  | Ppat_open(_,p)->collect(here@[Wire.Field "pattern"])p
  in
  let own = match p.ppat_desc with Ppat_var l->add here "variable" Value l []|Ppat_alias(_,l)->add here "alias" Value l []|Ppat_unpack l->(match l.txt with None->[]|Some n->let b : binder = {path=here;name=n;namespace=Module;role="unpack";span=l.loc} in [b])|_->[] in
  children @ own @ collect_attrs here p.ppat_attributes
