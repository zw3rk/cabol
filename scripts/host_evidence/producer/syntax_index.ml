open Parsetree
open Asttypes
module W = Wire
type result = { nodes:W.syntax_node list; occurrences:W.pattern_occurrence list; declarations:W.declaration list; applications:W.application list; obligations:W.obligation list }
type acc = { src:W.source_ref; host:string; mutable ns:W.syntax_node list; mutable occ:W.pattern_occurrence list; mutable ds:W.declaration list; mutable apps:W.application list; mutable obs:W.obligation list; mutable patterns:(W.node_ref * Parsetree.pattern) list; by_path:(string,W.node_ref) Hashtbl.t }
let empty src = {src;host=Identity.host_id src;ns=[];occ=[];ds=[];apps=[];obs=[];patterns=[];by_path=Hashtbl.create 257}
let span (loc:Location.t) =
  let start_byte = max 0 loc.Location.loc_start.Lexing.pos_cnum in
  let end_byte = max start_byte loc.Location.loc_end.Lexing.pos_cnum in
  {W.start_byte;end_byte;ghost=loc.Location.loc_ghost}
let path_key p = W.path_to_string p
let add_node a path constructor loc = let s=span loc in let n={W.host=a.host;path;constructor;span=s} in let k=path_key path in if Hashtbl.mem a.by_path k then failwith("duplicate AST path "^k) else Hashtbl.add a.by_path k n; a.ns <- {W.node=n;children=[]}::a.ns;n
let add_synthetic a path kind loc = add_node a path kind loc
let loc_of_longident l = l.loc
let expr_constructor = function Pexp_ident _->"Pexp_ident"|Pexp_constant _->"Pexp_constant"|Pexp_let _->"Pexp_let"|Pexp_function _->"Pexp_function"|Pexp_apply _->"Pexp_apply"|Pexp_match _->"Pexp_match"|Pexp_try _->"Pexp_try"|Pexp_tuple _->"Pexp_tuple"|Pexp_construct _->"Pexp_construct"|Pexp_variant _->"Pexp_variant"|Pexp_record _->"Pexp_record"|Pexp_field _->"Pexp_field"|Pexp_setfield _->"Pexp_setfield"|Pexp_array _->"Pexp_array"|Pexp_ifthenelse _->"Pexp_ifthenelse"|Pexp_sequence _->"Pexp_sequence"|Pexp_while _->"Pexp_while"|Pexp_for _->"Pexp_for"|Pexp_constraint _->"Pexp_constraint"|Pexp_coerce _->"Pexp_coerce"|Pexp_send _->"Pexp_send"|Pexp_new _->"Pexp_new"|Pexp_setinstvar _->"Pexp_setinstvar"|Pexp_override _->"Pexp_override"|Pexp_letmodule _->"Pexp_letmodule"|Pexp_letexception _->"Pexp_letexception"|Pexp_assert _->"Pexp_assert"|Pexp_lazy _->"Pexp_lazy"|Pexp_poly _->"Pexp_poly"|Pexp_object _->"Pexp_object"|Pexp_newtype _->"Pexp_newtype"|Pexp_pack _->"Pexp_pack"|Pexp_open _->"Pexp_open"|Pexp_letop _->"Pexp_letop"|Pexp_extension _->"Pexp_extension"|Pexp_unreachable->"Pexp_unreachable"
let pattern_constructor = function Ppat_any->"Ppat_any"|Ppat_var _->"Ppat_var"|Ppat_alias _->"Ppat_alias"|Ppat_constant _->"Ppat_constant"|Ppat_interval _->"Ppat_interval"|Ppat_tuple _->"Ppat_tuple"|Ppat_construct _->"Ppat_construct"|Ppat_variant _->"Ppat_variant"|Ppat_record _->"Ppat_record"|Ppat_array _->"Ppat_array"|Ppat_or _->"Ppat_or"|Ppat_constraint _->"Ppat_constraint"|Ppat_type _->"Ppat_type"|Ppat_lazy _->"Ppat_lazy"|Ppat_unpack _->"Ppat_unpack"|Ppat_exception _->"Ppat_exception"|Ppat_effect _->"Ppat_effect"|Ppat_extension _->"Ppat_extension"|Ppat_open _->"Ppat_open"
let type_constructor = function Ptyp_any->"Ptyp_any"|Ptyp_var _->"Ptyp_var"|Ptyp_arrow _->"Ptyp_arrow"|Ptyp_tuple _->"Ptyp_tuple"|Ptyp_constr _->"Ptyp_constr"|Ptyp_object _->"Ptyp_object"|Ptyp_class _->"Ptyp_class"|Ptyp_alias _->"Ptyp_alias"|Ptyp_variant _->"Ptyp_variant"|Ptyp_poly _->"Ptyp_poly"|Ptyp_package _->"Ptyp_package"|Ptyp_open _->"Ptyp_open"|Ptyp_extension _->"Ptyp_extension"
let rec attrs a p xs = List.iteri(fun i x->let n=add_node a (p@[W.Element("attribute",i)]) "attribute" x.attr_loc in payload a (n.W.path@[W.Field "payload"]) x.attr_payload)xs
and payload a p = function PStr s->List.iteri(fun i x->structure_item a(p@[W.Element("structure",i)])x)s|PSig s->List.iteri(fun i x->signature_item a(p@[W.Element("signature",i)])x)s|PTyp t->core_type a(p@[W.Field "type"])t|PPat(q,e)->pattern a(p@[W.Field "pattern"])q;Option.iter(fun e->expr a(p@[W.Field "guard"])e)e
and pattern a p x = let n=add_node a p (pattern_constructor x.ppat_desc) x.ppat_loc in a.patterns <- (n,x)::a.patterns; attrs a p x.ppat_attributes; (match x.ppat_desc with
 | Ppat_any|Ppat_var _|Ppat_constant _|Ppat_interval _|Ppat_type _|Ppat_unpack _->()
 | Ppat_alias(q,_)->pattern a(p@[W.Field "pattern"])q
 | Ppat_tuple qs|Ppat_array qs->List.iteri(fun i q->pattern a(p@[W.Element("element",i)])q)qs
 | Ppat_construct(_,Some(_,q))->pattern a(p@[W.Field "argument"])q
 | Ppat_construct(_,None)|Ppat_variant(_,None)->()
 | Ppat_variant(_,Some q)->pattern a(p@[W.Field "argument"])q
 | Ppat_record(qs,_)->List.iteri(fun i (_,q)->pattern a(p@[W.Element("field",i)])q)qs
 | Ppat_or(l,r)->pattern a(p@[W.Field "left"])l;pattern a(p@[W.Field "right"])r
 | Ppat_constraint(q,t)->pattern a(p@[W.Field "pattern"])q;core_type a(p@[W.Field "type"])t
 | Ppat_lazy q|Ppat_exception q->pattern a(p@[W.Field "pattern"])q
 | Ppat_effect(q,r)->pattern a(p@[W.Field "operation"])q;pattern a(p@[W.Field "continuation"])r
 | Ppat_extension(_,x)->payload a(p@[W.Field "extension_payload"])x
 | Ppat_open(_,q)->pattern a(p@[W.Field "pattern"])q); ignore n
and core_type a p x = let n=add_node a p (type_constructor x.ptyp_desc) x.ptyp_loc in attrs a p x.ptyp_attributes;(match x.ptyp_desc with
 | Ptyp_any|Ptyp_var _->()
 | Ptyp_arrow(_,x,y)->core_type a(p@[W.Field "left"])x;core_type a(p@[W.Field "right"])y
 | Ptyp_tuple xs|Ptyp_constr(_,xs)|Ptyp_class(_,xs)->List.iteri(fun i x->core_type a(p@[W.Element("argument",i)])x)xs
 | Ptyp_object(fs,_)->List.iteri(fun i f->match f.pof_desc with Otag(_,t)->core_type a(p@[W.Element("field",i)])t|Oinherit t->core_type a(p@[W.Element("field",i)])t)fs
 | Ptyp_alias(t,_)->core_type a(p@[W.Field "type"])t
 | Ptyp_variant(rs,_,_)->List.iteri(fun i r->match r.prf_desc with Rtag(_,_,ts)->List.iteri(fun j t->core_type a(p@[W.Element("row",i);W.Element("type",j)])t)ts|Rinherit t->core_type a(p@[W.Element("row",i)])t)rs
 | Ptyp_poly(_,t)->core_type a(p@[W.Field "body"])t
 | Ptyp_package(_,xs)->List.iteri(fun i (_,t)->core_type a(p@[W.Element("package_type",i)])t)xs
 | Ptyp_open(_,t)->core_type a(p@[W.Field "body"])t
 | Ptyp_extension(_,q)->payload a(p@[W.Field "extension_payload"])q);ignore n
and constant a p c = ignore(add_node a p "constant" c.pconst_loc)
and expr a p x = let n=add_node a p (expr_constructor x.pexp_desc) x.pexp_loc in attrs a p x.pexp_attributes; (match x.pexp_desc with
 | Pexp_ident _|Pexp_new _|Pexp_unreachable->()
 | Pexp_constant c->constant a(p@[W.Field "constant"])c
 | Pexp_let(_,bs,b)->List.iteri(fun i v->ignore(add_node a(p@[W.Element("binding",i)]) "value_binding" v.pvb_loc);pattern a(p@[W.Element("binding",i);W.Field "pattern"])v.pvb_pat;value_constraint a(p@[W.Element("binding",i);W.Field "constraint"])v.pvb_constraint;expr a(p@[W.Element("binding",i);W.Field "rhs"])v.pvb_expr)bs;expr a(p@[W.Field "body"])b
 | Pexp_function(ps,c,b)->List.iteri(fun i p0->function_param a(p@[W.Element("parameter",i)])p0)ps;type_constraint a(p@[W.Field "constraint"])c;function_body a(p@[W.Field "body"])b
 | Pexp_apply(f,xs)->expr a(p@[W.Field "callee"])f;let callee=Hashtbl.find a.by_path(W.path_to_string(p@[W.Field "callee"])) in let args=List.mapi(fun i (l,e)->expr a(p@[W.Element("argument",i)])e;let q=Hashtbl.find a.by_path(W.path_to_string(p@[W.Element("argument",i)])) in {W.position=i;label=(match l with Nolabel->""|Labelled s->"~"^s|Optional s->"?"^s);expression=q})xs in a.apps <- {W.node=n;callee;arguments=args;environment=Identity.sha256("environment:"^a.host^":"^W.path_to_string p);callee_resolution=Needs_context{context_obligation=Identity.obligation_id ~host:a.host n ~kind:"lexical-resolution"}}::a.apps
 | Pexp_match(x,cs)|Pexp_try(x,cs)->expr a(p@[W.Field "scrutinee"])x;List.iteri(fun i c->case a(p@[W.Element("case",i)])c)cs
 | Pexp_tuple xs|Pexp_array xs->List.iteri(fun i x->expr a(p@[W.Element("element",i)])x)xs
 | Pexp_construct(_,x)|Pexp_variant(_,x)->Option.iter(fun x->expr a(p@[W.Field "argument"])x)x
 | Pexp_record(xs,b)->Option.iter(fun x->expr a(p@[W.Field "base"])x)b;List.iteri(fun i (_,x)->expr a(p@[W.Element("field",i)])x)xs
 | Pexp_field(x,_)|Pexp_send(x,_)|Pexp_assert x|Pexp_lazy x->expr a(p@[W.Field "expression"])x
 | Pexp_setfield(x,_,y)->expr a(p@[W.Field "object"])x;expr a(p@[W.Field "value"])y
 | Pexp_ifthenelse(x,y,z)->expr a(p@[W.Field "condition"])x;expr a(p@[W.Field "then"])y;Option.iter(fun x->expr a(p@[W.Field "else"])x)z
 | Pexp_sequence(x,y)->expr a(p@[W.Field "left"])x;expr a(p@[W.Field "right"])y
 | Pexp_while(x,y)->expr a(p@[W.Field "condition"])x;expr a(p@[W.Field "body"])y
 | Pexp_for(q,x,y,_,z)->pattern a(p@[W.Field "pattern"])q;expr a(p@[W.Field "start"])x;expr a(p@[W.Field "stop"])y;expr a(p@[W.Field "body"])z
 | Pexp_constraint(x,t)->expr a(p@[W.Field "expression"])x;core_type a(p@[W.Field "type"])t
 | Pexp_coerce(x,y,z)->expr a(p@[W.Field "expression"])x;Option.iter(core_type a(p@[W.Field "from"]))y;core_type a(p@[W.Field "to"])z
 | Pexp_setinstvar(_,x)->expr a(p@[W.Field "value"])x
 | Pexp_override xs->List.iteri(fun i (_,x)->expr a(p@[W.Element("field",i)])x)xs
 | Pexp_letmodule(_,m,x)->module_expr a(p@[W.Field "module"])m;expr a(p@[W.Field "body"])x
 | Pexp_letexception(ex,x)->extension_constructor a(p@[W.Field "exception"])ex;expr a(p@[W.Field "body"])x
 | Pexp_poly(x,t)->expr a(p@[W.Field "expression"])x;Option.iter(core_type a(p@[W.Field "type"]))t
 | Pexp_object o->pattern a(p@[W.Field "self"])o.pcstr_self;List.iteri(fun i f->class_field a(p@[W.Element("field",i)])f)o.pcstr_fields
 | Pexp_newtype(_,x)->expr a(p@[W.Field "body"])x
 | Pexp_pack m->module_expr a(p@[W.Field "module"])m
 | Pexp_open(o,x)->module_expr a(p@[W.Field "open"])o.popen_expr;expr a(p@[W.Field "body"])x
 | Pexp_letop l->binding_op a(p@[W.Field "operator"])l.let_;List.iteri(fun i o->binding_op a(p@[W.Element("and_operator",i)])o)l.ands;expr a(p@[W.Field "body"])l.body
 | Pexp_extension(_,q)->payload a(p@[W.Field "extension_payload"])q);ignore n
and function_param a p x = let n=add_node a p "function_param" x.pparam_loc in match x.pparam_desc with Pparam_val(_,d,q)->Option.iter(fun x->expr a(p@[W.Field "default"])x)d;pattern a(p@[W.Field "pattern"])q|Pparam_newtype _->ignore n
and function_body a p = function Pfunction_body x->expr a p x|Pfunction_cases(cs,l,ats)->List.iteri(fun i c->case a(p@[W.Element("case",i)])c)cs;attrs a p ats
and case a p c = let n=add_node a p "case" c.pc_lhs.ppat_loc in pattern a(p@[W.Field "pattern"])c.pc_lhs;Option.iter(fun x->expr a(p@[W.Field "guard"])x)c.pc_guard;expr a(p@[W.Field "rhs"])c.pc_rhs;ignore n
and binding_op a p x = let n=add_node a p "binding_operator" x.pbop_loc in ignore(add_synthetic a(p@[W.Field "name"]) "identifier" x.pbop_op.loc);pattern a(p@[W.Field "pattern"])x.pbop_pat;expr a(p@[W.Field "rhs"])x.pbop_exp;ignore n
and value_constraint a p = function None->()|Some(Pvc_constraint x)->List.iteri(fun i l->ignore(add_synthetic a(p@[W.Element("univariable",i)]) "type_variable" l.loc))x.locally_abstract_univars;core_type a(p@[W.Field "type"])x.typ|Some(Pvc_coercion x)->Option.iter(core_type a(p@[W.Field "ground"]))x.ground;core_type a(p@[W.Field "coercion"])x.coercion
and type_constraint a p = function None->()|Some(Pconstraint t)->core_type a p t|Some(Pcoerce(x,y))->Option.iter(core_type a(p@[W.Field "from"]))x;core_type a(p@[W.Field "to"])y
and module_expr a p x = let n=add_node a p "module_expr" x.pmod_loc in attrs a p x.pmod_attributes;(match x.pmod_desc with Pmod_ident _|Pmod_extension _->(match x.pmod_desc with Pmod_extension(_,q)->payload a(p@[W.Field "extension_payload"])q|_->())|Pmod_structure s->List.iteri(fun i x->structure_item a(p@[W.Element("structure",i)])x)s|Pmod_functor(fp,m)->functor_param a(p@[W.Field "parameter"])fp;module_expr a(p@[W.Field "body"])m|Pmod_apply(x,y)->module_expr a(p@[W.Field "functor"])x;module_expr a(p@[W.Field "argument"])y|Pmod_apply_unit m->module_expr a(p@[W.Field "functor"])m|Pmod_constraint(m,t)->module_expr a(p@[W.Field "module"])m;module_type a(p@[W.Field "constraint"])t|Pmod_unpack e->expr a(p@[W.Field "expression"])e);ignore n
and module_type a p x = let n=add_node a p "module_type" x.pmty_loc in attrs a p x.pmty_attributes;(match x.pmty_desc with Pmty_ident _|Pmty_alias _|Pmty_extension _->(match x.pmty_desc with Pmty_extension(_,q)->payload a(p@[W.Field "extension_payload"])q|_->())|Pmty_signature s->List.iteri(fun i x->signature_item a(p@[W.Element("signature",i)])x)s|Pmty_functor(fp,m)->functor_param a(p@[W.Field "parameter"])fp;module_type a(p@[W.Field "body"])m|Pmty_with(m,cs)->module_type a(p@[W.Field "module"])m;List.iteri(fun i c->with_constraint a(p@[W.Element("constraint",i)])c)cs|Pmty_typeof m->module_expr a(p@[W.Field "module"])m);ignore n
and functor_param a p = function Unit->ignore(add_synthetic a p "functor_unit" Location.none)|Named(_,m)->module_type a p m
and with_constraint a p = function Pwith_type(_,t)|Pwith_typesubst(_,t)->type_decl a(p@[W.Field "type"])t|Pwith_modtype(_,m)|Pwith_modtypesubst(_,m)->module_type a(p@[W.Field "module_type"])m|Pwith_module _|Pwith_modsubst _->()
and constructor_args a p = function Pcstr_tuple ts->List.iteri(fun i t->core_type a(p@[W.Element("argument",i)])t)ts|Pcstr_record ls->List.iteri(fun i l->label_decl a(p@[W.Element("label",i)])l)ls
and constructor_decl a p c = let n=add_node a p "constructor_declaration" c.pcd_loc in List.iteri(fun i l->ignore(add_synthetic a(p@[W.Element("existential",i)]) "type_variable" l.loc))c.pcd_vars;constructor_args a(p@[W.Field "arguments"])c.pcd_args;Option.iter(core_type a(p@[W.Field "result"]))c.pcd_res;ignore n
and label_decl a p l = let n=add_node a p "label_declaration" l.pld_loc in core_type a(p@[W.Field "type"])l.pld_type;ignore n
and type_decl a p t = let n=add_node a p "type_declaration" t.ptype_loc in List.iteri(fun i (x,_)->core_type a(p@[W.Element("parameter",i)])x)t.ptype_params;List.iteri(fun i (x,y,_)->core_type a(p@[W.Element("constraint",i);W.Field "left"])x;core_type a(p@[W.Element("constraint",i);W.Field "right"])y)t.ptype_cstrs;(match t.ptype_kind with Ptype_abstract|Ptype_open->()|Ptype_variant cs->List.iteri(fun i c->constructor_decl a(p@[W.Element("constructor",i)])c)cs|Ptype_record ls->List.iteri(fun i l->label_decl a(p@[W.Element("label",i)])l)ls);Option.iter(core_type a(p@[W.Field "manifest"]))t.ptype_manifest;ignore n
and extension_constructor a p c = let n=add_node a p "extension_constructor" c.pext_loc in (match c.pext_kind with Pext_decl(xs,args,r)->List.iteri(fun i x->ignore(add_synthetic a(p@[W.Element("existential",i)]) "type_variable" x.loc))xs;constructor_args a(p@[W.Field "arguments"])args;Option.iter(core_type a(p@[W.Field "result"]))r|Pext_rebind _->());ignore n
and typext a p x = let n=add_node a p "type_extension" x.ptyext_loc in List.iteri(fun i (t,_)->core_type a(p@[W.Element("parameter",i)])t)x.ptyext_params;List.iteri(fun i c->extension_constructor a(p@[W.Element("constructor",i)])c)x.ptyext_constructors;ignore n
and type_exception a p x = let n=add_node a p "type_exception" x.ptyexn_loc in extension_constructor a(p@[W.Field "constructor"])x.ptyexn_constructor;ignore n
and value_desc a p x = let n=add_node a p "value_description" x.pval_loc in core_type a(p@[W.Field "type"])x.pval_type;ignore n
and module_binding a p x = let n=add_node a p "module_binding" x.pmb_loc in (match x.pmb_name.txt with None->()|Some _->ignore(add_synthetic a(p@[W.Field "name"]) "identifier" x.pmb_name.loc));module_expr a(p@[W.Field "expression"])x.pmb_expr;ignore n
and module_type_decl a p x = let n=add_node a p "module_type_declaration" x.pmtd_loc in ignore(add_synthetic a(p@[W.Field "name"]) "identifier" x.pmtd_name.loc);Option.iter(module_type a(p@[W.Field "module_type"]))x.pmtd_type;ignore n
and class_type a p x = let n=add_node a p "class_type" x.pcty_loc in (match x.pcty_desc with Pcty_constr(_,ts)->List.iteri(fun i t->core_type a(p@[W.Element("argument",i)])t)ts|Pcty_signature s->core_type a(p@[W.Field "self"])s.pcsig_self;List.iteri(fun i f->class_type_field a(p@[W.Element("field",i)])f)s.pcsig_fields|Pcty_arrow(_,t,c)->core_type a(p@[W.Field "argument"])t;class_type a(p@[W.Field "result"])c|Pcty_extension(_,q)->payload a(p@[W.Field "extension_payload"])q|Pcty_open(_,c)->class_type a(p@[W.Field "body"])c);ignore n
and class_type_field a p x = let n=add_node a p "class_type_field" x.pctf_loc in (match x.pctf_desc with Pctf_inherit c->class_type a(p@[W.Field "class"])c|Pctf_val(_,_,_,t)|Pctf_method(_,_,_,t)->core_type a(p@[W.Field "type"])t|Pctf_constraint(x,y)->core_type a(p@[W.Field "left"])x;core_type a(p@[W.Field "right"])y|Pctf_attribute x->payload a(p@[W.Field "attribute_payload"])x.attr_payload|Pctf_extension(_,q)->payload a(p@[W.Field "extension_payload"])q);ignore n
and class_expr a p x = let n=add_node a p "class_expr" x.pcl_loc in (match x.pcl_desc with Pcl_constr(_,ts)->List.iteri(fun i t->core_type a(p@[W.Element("argument",i)])t)ts|Pcl_structure s->pattern a(p@[W.Field "self"])s.pcstr_self;List.iteri(fun i f->class_field a(p@[W.Element("field",i)])f)s.pcstr_fields|Pcl_fun(_,d,q,c)->Option.iter(expr a(p@[W.Field "default"]))d;pattern a(p@[W.Field "pattern"])q;class_expr a(p@[W.Field "body"])c|Pcl_apply(c,xs)->class_expr a(p@[W.Field "callee"])c;List.iteri(fun i (_,e)->expr a(p@[W.Element("argument",i)])e)xs|Pcl_let(_,bs,c)->List.iteri(fun i b->pattern a(p@[W.Element("binding",i);W.Field "pattern"])b.pvb_pat;expr a(p@[W.Element("binding",i);W.Field "rhs"])b.pvb_expr)bs;class_expr a(p@[W.Field "body"])c|Pcl_constraint(c,t)->class_expr a(p@[W.Field "class"])c;class_type a(p@[W.Field "type"])t|Pcl_extension(_,q)->payload a(p@[W.Field "extension_payload"])q|Pcl_open(_,c)->class_expr a(p@[W.Field "body"])c);ignore n
and class_field a p x = let n=add_node a p "class_field" x.pcf_loc in (match x.pcf_desc with Pcf_inherit(_,c,_)->class_expr a(p@[W.Field "class"])c|Pcf_val(_,_,k)|Pcf_method(_,_,k)->(match k with Cfk_virtual t->core_type a(p@[W.Field "type"])t|Cfk_concrete(_,e)->expr a(p@[W.Field "expression"])e)|Pcf_constraint(x,y)->core_type a(p@[W.Field "left"])x;core_type a(p@[W.Field "right"])y|Pcf_initializer e->expr a(p@[W.Field "initializer"])e|Pcf_attribute x->payload a(p@[W.Field "attribute_payload"])x.attr_payload|Pcf_extension(_,q)->payload a(p@[W.Field "extension_payload"])q);ignore n
and class_decl a p x = let n=add_node a p "class_declaration" x.pci_loc in class_expr a(p@[W.Field "expression"])x.pci_expr;ignore n
and class_type_decl a p x = let n=add_node a p "class_type_declaration" x.pci_loc in class_type a(p@[W.Field "expression"])x.pci_expr;ignore n
and structure_item a p x = let n=add_node a p "structure_item" x.pstr_loc in (match x.pstr_desc with Pstr_eval(e,_)->expr a(p@[W.Field "expression"])e|Pstr_value(_,bs)->List.iteri(fun i b->ignore(add_node a(p@[W.Element("binding",i)]) "value_binding" b.pvb_loc);pattern a(p@[W.Element("binding",i);W.Field "pattern"])b.pvb_pat;value_constraint a(p@[W.Element("binding",i);W.Field "constraint"])b.pvb_constraint;expr a(p@[W.Element("binding",i);W.Field "rhs"])b.pvb_expr)bs|Pstr_primitive v->value_desc a(p@[W.Field "value"])v|Pstr_type(_,ts)->List.iteri(fun i t->type_decl a(p@[W.Element("type",i)])t)ts|Pstr_typext x->typext a(p@[W.Field "type_extension"])x|Pstr_exception x->type_exception a(p@[W.Field "exception"])x|Pstr_module m->module_binding a(p@[W.Field "module"])m|Pstr_recmodule ms->List.iteri(fun i m->module_binding a(p@[W.Element("module",i)])m)ms|Pstr_modtype m->module_type_decl a(p@[W.Field "module_type"])m|Pstr_open o->module_expr a(p@[W.Field "open"])o.popen_expr|Pstr_class cs->List.iteri(fun i c->class_decl a(p@[W.Element("class",i)])c)cs|Pstr_class_type cs->List.iteri(fun i c->class_type_decl a(p@[W.Element("class_type",i)])c)cs|Pstr_include i->module_expr a(p@[W.Field "include"])i.pincl_mod|Pstr_attribute x->payload a(p@[W.Field "attribute_payload"])x.attr_payload|Pstr_extension(_,q)->List.iteri(fun i x->let an=add_node a(p@[W.Element("attribute",i)]) "attribute" x.attr_loc in payload a(an.W.path@[W.Field "payload"])x.attr_payload)q);ignore n
and signature_item a p x = let n=add_node a p "signature_item" x.psig_loc in (match x.psig_desc with Psig_value v->value_desc a(p@[W.Field "value"])v|Psig_type(_,ts)|Psig_typesubst ts->List.iteri(fun i t->type_decl a(p@[W.Element("type",i)])t)ts|Psig_typext x->typext a(p@[W.Field "type_extension"])x|Psig_exception x->type_exception a(p@[W.Field "exception"])x|Psig_module m->ignore(add_synthetic a(p@[W.Field "name"]) "identifier" m.pmd_name.loc);module_type a(p@[W.Field "module_type"])m.pmd_type|Psig_modsubst x->ignore(add_synthetic a(p@[W.Field "name"]) "identifier" x.pms_name.loc)|Psig_recmodule ms->List.iteri(fun i m->module_type a(p@[W.Element("module",i)])m.pmd_type)ms|Psig_modtype m->module_type_decl a(p@[W.Field "module_type"])m|Psig_modtypesubst m->module_type_decl a(p@[W.Field "module_type"])m|Psig_open _|Psig_include _->()|Psig_class cs->List.iteri(fun i c->class_type a(p@[W.Element("class",i)])c.pci_expr)cs|Psig_class_type cs->List.iteri(fun i c->class_type_decl a(p@[W.Element("class_type",i)])c)cs|Psig_attribute x->payload a(p@[W.Field "attribute_payload"])x.attr_payload|Psig_extension(_,q)->List.iteri(fun i x->let an=add_node a(p@[W.Element("attribute",i)]) "attribute" x.attr_loc in payload a(an.W.path@[W.Field "payload"])x.attr_payload)q);ignore n
let add_direct a owner role ns name loc =
  let path = owner.W.path @ [W.Field "name"] in
  let occ = match Hashtbl.find_opt a.by_path (W.path_to_string path) with
    | Some existing -> existing
    | None -> add_synthetic a path "identifier" loc in
  let bg=Identity.binding_group(W.path_to_string owner.path^":"^role) in
  let id=Identity.declaration_id ~host:a.host ns ~owner ~role ~name_occurrences:[occ] in
  a.ds <- {W.id;namespace=ns;name;origin=Source{owner_node=owner;name_occurrences=[occ]};binding_group=bg;declared_type=None}::a.ds
let binder_name_node a (b:Pattern_bindings.binder) =
  let path = b.path @ [W.Field "name"] in
  match Hashtbl.find_opt a.by_path (W.path_to_string path) with
  | Some node -> node
  | None -> add_synthetic a path "identifier" b.span
let add_pattern_decls a owner p = let bs=Pattern_bindings.collect owner.W.path p in let groups=Hashtbl.create 9 in List.iter(fun (b:Pattern_bindings.binder)->let k=W.namespace_to_string b.namespace^":"^b.name in let xs=match Hashtbl.find_opt groups k with None->[]|Some xs->xs in Hashtbl.replace groups k (b::xs))bs;Hashtbl.iter(fun _ (bs : Pattern_bindings.binder list)->let b=(List.hd bs : Pattern_bindings.binder) in let nodes=List.map (binder_name_node a) bs in let bg=Identity.binding_group(W.path_to_string owner.path) in let id=Identity.declaration_id ~host:a.host b.namespace ~owner ~role:b.role ~name_occurrences:nodes in let d={W.id;namespace=b.namespace;name=b.name;origin=Source{owner_node=owner;name_occurrences=nodes};binding_group=bg;declared_type=None} in a.ds<-d::a.ds;List.iter(fun (b:Pattern_bindings.binder)->let n=binder_name_node a b in a.occ <- {W.id=Identity.occurrence_id ~host:a.host n ~name:b.name ~role:b.role;node=n;name=b.name;namespace=b.namespace;role=b.role;logical_binding=id}::a.occ)bs)groups
let declare_type_members a p i t =
  match t.ptype_kind with
  | Ptype_abstract | Ptype_open -> ()
  | Ptype_variant constructors ->
      List.iteri
        (fun j c ->
          let path = p @ [W.Element ("type", i); W.Element ("constructor", j)] in
          let owner = match Hashtbl.find_opt a.by_path (W.path_to_string path) with
            | Some node -> node
            | None -> failwith ("missing type owner " ^ W.path_to_string path) in
          add_direct a owner "constructor" Constructor c.pcd_name.txt c.pcd_name.loc)
        constructors
  | Ptype_record labels ->
      List.iteri
        (fun j l ->
          let path = p @ [W.Element ("type", i); W.Element ("label", j)] in
          let owner = match Hashtbl.find_opt a.by_path (W.path_to_string path) with
            | Some node -> node
            | None -> failwith ("missing type owner " ^ W.path_to_string path) in
          add_direct a owner "label" Record_label l.pld_name.txt l.pld_name.loc)
        labels

let rec declare_structure a p x =
  match x.pstr_desc with
  | Pstr_value _ -> ()
  | Pstr_primitive v ->
      let owner = Hashtbl.find a.by_path (W.path_to_string (p @ [W.Field "value"])) in
      add_direct a owner "primitive" Value v.pval_name.txt v.pval_name.loc
  | Pstr_type (_, types) ->
      List.iteri
        (fun i t ->
          let path = p @ [W.Element ("type", i)] in
          let owner = match Hashtbl.find_opt a.by_path (W.path_to_string path) with
            | Some node -> node
            | None -> failwith ("missing structure type owner " ^ W.path_to_string path) in
          add_direct a owner "type" Type t.ptype_name.txt t.ptype_name.loc;
          declare_type_members a p i t)
        types
  | Pstr_module m ->
      let owner = Hashtbl.find a.by_path (W.path_to_string (p @ [W.Field "module"])) in
      (match m.pmb_name.txt with
       | None -> ()
       | Some name -> add_direct a owner "module" Module name m.pmb_name.loc);
      declare_module_expr a (p @ [W.Field "module"; W.Field "expression"]) m.pmb_expr
  | Pstr_recmodule modules ->
      List.iteri
        (fun i m ->
          let path = p @ [W.Element ("module", i)] in
          let owner = Hashtbl.find a.by_path (W.path_to_string path) in
          (match m.pmb_name.txt with
           | None -> ()
           | Some name -> add_direct a owner "module" Module name m.pmb_name.loc);
          declare_module_expr a (p @ [W.Element ("module", i); W.Field "expression"]) m.pmb_expr)
        modules
  | Pstr_modtype m ->
      let owner = Hashtbl.find a.by_path (W.path_to_string (p @ [W.Field "module_type"])) in
      add_direct a owner "module_type" Module_type m.pmtd_name.txt m.pmtd_name.loc
  | Pstr_exception x ->
      let owner = Hashtbl.find a.by_path (W.path_to_string (p @ [W.Field "exception"])) in
      let c = x.ptyexn_constructor in
      add_direct a owner "exception" Constructor c.pext_name.txt c.pext_name.loc
  | Pstr_class classes ->
      List.iteri
        (fun i c ->
          let path = p @ [W.Element ("class", i)] in
          let owner = Hashtbl.find a.by_path (W.path_to_string path) in
          add_direct a owner "class" Class c.pci_name.txt c.pci_name.loc)
        classes
  | Pstr_class_type classes ->
      List.iteri
        (fun i c ->
          let path = p @ [W.Element ("class_type", i)] in
          let owner = Hashtbl.find a.by_path (W.path_to_string path) in
          add_direct a owner "class_type" Class_type c.pci_name.txt c.pci_name.loc)
        classes
  | Pstr_eval _ | Pstr_typext _ | Pstr_open _ | Pstr_include _
  | Pstr_attribute _ | Pstr_extension _ -> ()
and declare_module_expr a p x =
  match x.pmod_desc with
  | Pmod_structure items ->
      List.iteri (fun i item -> declare_structure a (p @ [W.Element ("structure", i)]) item) items
  | Pmod_functor (_, body) -> declare_module_expr a (p @ [W.Field "body"]) body
  | Pmod_apply (f, arg) ->
      declare_module_expr a (p @ [W.Field "functor"]) f;
      declare_module_expr a (p @ [W.Field "argument"]) arg
  | Pmod_apply_unit f -> declare_module_expr a (p @ [W.Field "functor"]) f
  | Pmod_constraint (m, _) -> declare_module_expr a (p @ [W.Field "module"]) m
  | Pmod_ident _ | Pmod_extension _ | Pmod_unpack _ -> ()
and declare_module_type a p x =
  match x.pmty_desc with
  | Pmty_signature items ->
      List.iteri (fun i item -> declare_signature a (p @ [W.Element ("signature", i)]) item) items
  | Pmty_functor (_, body) -> declare_module_type a (p @ [W.Field "body"]) body
  | Pmty_with (m, _) -> declare_module_type a (p @ [W.Field "module"]) m
  | Pmty_typeof m -> declare_module_expr a (p @ [W.Field "module"]) m
  | Pmty_ident _ | Pmty_alias _ | Pmty_extension _ -> ()
and declare_signature a p x =
  match x.psig_desc with
  | Psig_value v ->
      let path = p @ [W.Field "value"] in
      let owner = match Hashtbl.find_opt a.by_path (W.path_to_string path) with
        | Some node -> node
        | None -> failwith ("missing declaration owner " ^ W.path_to_string path) in
      add_direct a owner "value" Value v.pval_name.txt v.pval_name.loc
  | Psig_type (_, types) | Psig_typesubst types ->
      List.iteri
        (fun i t ->
          let path = p @ [W.Element ("type", i)] in
          let owner = Hashtbl.find a.by_path (W.path_to_string path) in
          add_direct a owner "type" Type t.ptype_name.txt t.ptype_name.loc;
          declare_type_members a p i t)
        types
  | Psig_module m ->
      let owner = Hashtbl.find a.by_path (W.path_to_string (p @ [W.Field "module_type"])) in
      (match m.pmd_name.txt with
       | None -> ()
       | Some name -> add_direct a owner "module" Module name m.pmd_name.loc);
      declare_module_type a (p @ [W.Field "module_type"]) m.pmd_type
  | Psig_recmodule modules ->
      List.iteri
        (fun i m ->
          let path = p @ [W.Element ("module", i); W.Field "module_type"] in
          let owner = Hashtbl.find a.by_path (W.path_to_string path) in
          (match m.pmd_name.txt with
           | None -> ()
           | Some name -> add_direct a owner "module" Module name m.pmd_name.loc);
          declare_module_type a path m.pmd_type)
        modules
  | Psig_modtype m ->
      let owner = Hashtbl.find a.by_path (W.path_to_string (p @ [W.Field "module_type"])) in
      add_direct a owner "module_type" Module_type m.pmtd_name.txt m.pmtd_name.loc;
      Option.iter (declare_module_type a (p @ [W.Field "module_type"; W.Field "module_type"])) m.pmtd_type
  | Psig_modtypesubst m ->
      let owner = Hashtbl.find a.by_path (W.path_to_string (p @ [W.Field "module_type"])) in
      add_direct a owner "module_type" Module_type m.pmtd_name.txt m.pmtd_name.loc;
      Option.iter (declare_module_type a (p @ [W.Field "module_type"; W.Field "module_type"])) m.pmtd_type
  | Psig_typext _ | Psig_exception _ | Psig_modsubst _ | Psig_open _
  | Psig_include _ | Psig_class _ | Psig_class_type _ | Psig_attribute _
  | Psig_extension _ -> ()
let pattern_constructor_name s = String.length s >= 4 && String.sub s 0 4 = "Ppat"
let declare_pattern_owners a nodes =
  List.iter
    (fun ((s : W.node_ref), pattern) ->
      match List.rev s.W.path with
      | W.Field ("pattern" | "self") :: rev_parent ->
          let parent_path = List.rev rev_parent in
          (match Hashtbl.find_opt a.by_path (W.path_to_string parent_path) with
           | Some parent when not (pattern_constructor_name parent.W.constructor) ->
               add_pattern_decls a s pattern
           | _ -> ())
      | _ -> ())
    nodes
let add_edges host nodes =
  let children = Hashtbl.create (List.length nodes) in
  let add parent edge child =
    let key = W.path_to_string parent in
    let old = Option.value ~default:[] (Hashtbl.find_opt children key) in
    Hashtbl.replace children key (old @ [(edge, child)])
  in
  List.iter
    (fun (s : W.syntax_node) ->
      match List.rev s.W.node.path with
      | [] -> ()
      | edge :: rev_parent ->
          let parent = List.rev rev_parent in
          add parent edge
            (Identity.node_id ~host:s.W.node.host s.W.node.path
               ~constructor:s.W.node.constructor s.W.node.span))
    nodes;
  List.map
    (fun (s : W.syntax_node) ->
      { W.node = s.W.node;
        children = Option.value ~default:[] (Hashtbl.find_opt children (W.path_to_string s.W.node.path)) })
    nodes

let index ~source structure signature = let a=empty source in let root={W.host=a.host;path=[];constructor=(match structure,signature with Some _ ,_->"implementation"|_,Some _->"interface"|_->"unit");span={start_byte=0;end_byte=source.bytes;ghost=false}} in a.ns<-{W.node=root;children=[]}::a.ns;Hashtbl.add a.by_path "" root;(match structure with Some s->List.iteri(fun i x->structure_item a[W.Element("structure",i)]x)s|None->());(match signature with Some s->List.iteri(fun i x->signature_item a[W.Element("signature",i)]x)s|None->());(match structure with Some s->List.iteri(fun i x->declare_structure a[W.Element("structure",i)]x)s|None->());(match signature with Some s->List.iteri(fun i x->declare_signature a[W.Element("signature",i)]x)s|None->());declare_pattern_owners a a.patterns;let p=List.sort(fun (x:W.syntax_node) (y:W.syntax_node)->compare(W.path_to_string x.W.node.path)(W.path_to_string y.W.node.path))a.ns in let p=add_edges a.host p in let obligations=List.map(fun (x:W.application)->let n=x.W.node in {W.id=Identity.obligation_id ~host:a.host n ~kind:"lexical-resolution";node=n;kind="lexical-resolution";detail="Milestone C must resolve the callee in its lexical environment"})a.apps in let result : result = {nodes=p;occurrences=List.sort(fun (x:W.pattern_occurrence) (y:W.pattern_occurrence)->compare x.W.id y.W.id)a.occ;declarations=List.sort(fun (x:W.declaration) (y:W.declaration)->compare x.W.id y.W.id)a.ds;applications=List.sort(fun (x:W.application) (y:W.application)->compare (x.W.node.W.host ^ W.path_to_string x.node.path) (y.node.host ^ W.path_to_string y.node.path))a.apps;obligations} in result
