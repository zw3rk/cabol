open Parsetree
open Asttypes
open Ast_iterator
type report = { constructors:(string * int) list; binders:(string * int) list; binder_sites:(string * int * int) list; applications:int }
let bump tbl key = Hashtbl.replace tbl key (1+Option.value ~default:0 (Hashtbl.find_opt tbl key))
let expr_name = function Pexp_ident _->"Pexp_ident"|Pexp_constant _->"Pexp_constant"|Pexp_let _->"Pexp_let"|Pexp_function _->"Pexp_function"|Pexp_apply _->"Pexp_apply"|Pexp_match _->"Pexp_match"|Pexp_try _->"Pexp_try"|Pexp_tuple _->"Pexp_tuple"|Pexp_construct _->"Pexp_construct"|Pexp_variant _->"Pexp_variant"|Pexp_record _->"Pexp_record"|Pexp_field _->"Pexp_field"|Pexp_setfield _->"Pexp_setfield"|Pexp_array _->"Pexp_array"|Pexp_ifthenelse _->"Pexp_ifthenelse"|Pexp_sequence _->"Pexp_sequence"|Pexp_while _->"Pexp_while"|Pexp_for _->"Pexp_for"|Pexp_constraint _->"Pexp_constraint"|Pexp_coerce _->"Pexp_coerce"|Pexp_send _->"Pexp_send"|Pexp_new _->"Pexp_new"|Pexp_setinstvar _->"Pexp_setinstvar"|Pexp_override _->"Pexp_override"|Pexp_letmodule _->"Pexp_letmodule"|Pexp_letexception _->"Pexp_letexception"|Pexp_assert _->"Pexp_assert"|Pexp_lazy _->"Pexp_lazy"|Pexp_poly _->"Pexp_poly"|Pexp_object _->"Pexp_object"|Pexp_newtype _->"Pexp_newtype"|Pexp_pack _->"Pexp_pack"|Pexp_open _->"Pexp_open"|Pexp_letop _->"Pexp_letop"|Pexp_extension _->"Pexp_extension"|Pexp_unreachable->"Pexp_unreachable"
let pat_name = function Ppat_any->"Ppat_any"|Ppat_var _->"Ppat_var"|Ppat_alias _->"Ppat_alias"|Ppat_constant _->"Ppat_constant"|Ppat_interval _->"Ppat_interval"|Ppat_tuple _->"Ppat_tuple"|Ppat_construct _->"Ppat_construct"|Ppat_variant _->"Ppat_variant"|Ppat_record _->"Ppat_record"|Ppat_array _->"Ppat_array"|Ppat_or _->"Ppat_or"|Ppat_constraint _->"Ppat_constraint"|Ppat_type _->"Ppat_type"|Ppat_lazy _->"Ppat_lazy"|Ppat_unpack _->"Ppat_unpack"|Ppat_exception _->"Ppat_exception"|Ppat_effect _->"Ppat_effect"|Ppat_extension _->"Ppat_extension"|Ppat_open _->"Ppat_open"
let type_name = function Ptyp_any->"Ptyp_any"|Ptyp_var _->"Ptyp_var"|Ptyp_arrow _->"Ptyp_arrow"|Ptyp_tuple _->"Ptyp_tuple"|Ptyp_constr _->"Ptyp_constr"|Ptyp_object _->"Ptyp_object"|Ptyp_class _->"Ptyp_class"|Ptyp_alias _->"Ptyp_alias"|Ptyp_variant _->"Ptyp_variant"|Ptyp_poly _->"Ptyp_poly"|Ptyp_package _->"Ptyp_package"|Ptyp_open _->"Ptyp_open"|Ptyp_extension _->"Ptyp_extension"
let parse_and_count ~path =
  let ic=open_in_bin path in let n=in_channel_length ic in let text=really_input_string ic n in close_in ic; let lex=Lexing.from_string text in Location.init lex path;
  let cs=Hashtbl.create 97 and bs=Hashtbl.create 31 and sites=ref [] and applications=ref 0 in
  let bind (l : _ Location.loc) name =
    bump bs name;
    sites := (name, l.loc.Location.loc_start.Lexing.pos_cnum,
              l.loc.Location.loc_end.Lexing.pos_cnum) :: !sites in
  let base : Ast_iterator.iterator = Ast_iterator.default_iterator in
  let it={base with
    expr=(fun self x->bump cs (expr_name x.pexp_desc);(match x.pexp_desc with Pexp_apply _ -> incr applications | _ -> ());base.expr self x);
    pat=(fun self x->(match x.ppat_desc with Ppat_var l->bind l l.txt|Ppat_alias(_,l)->bind l l.txt|Ppat_unpack l->Option.iter(fun s->bind l s)l.txt|Ppat_construct(_,Some(xs,_))->List.iter(fun l->bind l l.txt)xs|_->());base.pat self x);
    typ=(fun self x->bump cs (type_name x.ptyp_desc);base.typ self x);
    structure_item=(fun self x->bump cs "structure_item";base.structure_item self x);
    signature_item=(fun self x->bump cs "signature_item";base.signature_item self x);
    module_expr=(fun self x->bump cs "module_expr";base.module_expr self x);
    module_type=(fun self x->bump cs "module_type";base.module_type self x);
    class_expr=(fun self x->bump cs "class_expr";base.class_expr self x);
    class_type=(fun self x->bump cs "class_type";base.class_type self x);
    value_binding=(fun self x->bump cs "value_binding";base.value_binding self x);
    type_declaration=(fun self x->bump cs "type_declaration";base.type_declaration self x);
    constructor_declaration=(fun self x->bump cs "constructor_declaration";base.constructor_declaration self x);
    label_declaration=(fun self x->bump cs "label_declaration";base.label_declaration self x);
  } in
  if Filename.check_suffix path ".mli" then it.signature it (Parse.interface lex) else it.structure it (Parse.implementation lex);
  {constructors=Hashtbl.fold(fun k v xs->(k,v)::xs)cs[];binders=Hashtbl.fold(fun k v xs->(k,v)::xs)bs[];binder_sites=List.rev !sites;applications = !applications}
