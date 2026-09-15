(* Independent compiler-libs observations for the reviewed Stage 2 sources.
   This file has no CABOL/product dependency and performs no lexical resolution.
   Addresses follow fields of the actual Parsetree. Typed descriptors and
   environments come only from the separately compiled CMT/CMTI. *)
open Asttypes
open Parsetree

let str s = Printf.sprintf "%S" s
let arr xs = "[" ^ String.concat "," xs ^ "]"
let obj xs = "{" ^ String.concat "," (List.map (fun (k,v) -> str k ^ ":" ^ v) xs) ^ "}"
let span loc = Printf.sprintf "[%d,%d,%b]" loc.Location.loc_start.Lexing.pos_cnum
    loc.Location.loc_end.Lexing.pos_cnum loc.Location.loc_ghost
let located loc = obj ["source", str loc.Location.loc_start.Lexing.pos_fname; "span", span loc]
let rec lid = function
  | Longident.Lident s -> s
  | Longident.Ldot (p,s) -> lid p ^ "." ^ s
  | Longident.Lapply (p,q) -> lid p ^ "(" ^ lid q ^ ")"
let label = function Nolabel -> obj ["kind",str "Nolabel"]
  | Labelled s -> obj ["kind",str "Labelled"; "name",str s]
  | Optional s -> obj ["kind",str "Optional"; "name",str s]
let field p f = if p = "" then f else p ^ "/" ^ f
let element p f n = field p f ^ "/" ^ string_of_int n

let pat_kind p = match p.ppat_desc with
  | Ppat_any -> "Ppat_any" | Ppat_var _ -> "Ppat_var" | Ppat_alias _ -> "Ppat_alias"
  | Ppat_constant _ -> "Ppat_constant" | Ppat_interval _ -> "Ppat_interval"
  | Ppat_tuple _ -> "Ppat_tuple" | Ppat_construct _ -> "Ppat_construct"
  | Ppat_variant _ -> "Ppat_variant" | Ppat_record _ -> "Ppat_record"
  | Ppat_array _ -> "Ppat_array" | Ppat_or _ -> "Ppat_or"
  | Ppat_constraint _ -> "Ppat_constraint" | Ppat_type _ -> "Ppat_type"
  | Ppat_lazy _ -> "Ppat_lazy" | Ppat_unpack _ -> "Ppat_unpack"
  | Ppat_exception _ -> "Ppat_exception" | Ppat_effect _ -> "Ppat_effect"
  | Ppat_extension _ -> "Ppat_extension" | Ppat_open _ -> "Ppat_open"

let expr_kind e = match e.pexp_desc with
  | Pexp_ident _ -> "Pexp_ident" | Pexp_constant _ -> "Pexp_constant"
  | Pexp_let _ -> "Pexp_let" | Pexp_function _ -> "Pexp_function"
  | Pexp_apply _ -> "Pexp_apply" | Pexp_match _ -> "Pexp_match" | Pexp_try _ -> "Pexp_try"
  | Pexp_tuple _ -> "Pexp_tuple" | Pexp_construct _ -> "Pexp_construct"
  | Pexp_variant _ -> "Pexp_variant" | Pexp_record _ -> "Pexp_record"
  | Pexp_field _ -> "Pexp_field" | Pexp_setfield _ -> "Pexp_setfield"
  | Pexp_array _ -> "Pexp_array" | Pexp_ifthenelse _ -> "Pexp_ifthenelse"
  | Pexp_sequence _ -> "Pexp_sequence" | Pexp_while _ -> "Pexp_while"
  | Pexp_for _ -> "Pexp_for" | Pexp_constraint _ -> "Pexp_constraint"
  | Pexp_coerce _ -> "Pexp_coerce" | Pexp_send _ -> "Pexp_send" | Pexp_new _ -> "Pexp_new"
  | Pexp_setinstvar _ -> "Pexp_setinstvar" | Pexp_override _ -> "Pexp_override"
  | Pexp_letmodule _ -> "Pexp_letmodule" | Pexp_letexception _ -> "Pexp_letexception"
  | Pexp_assert _ -> "Pexp_assert" | Pexp_lazy _ -> "Pexp_lazy" | Pexp_poly _ -> "Pexp_poly"
  | Pexp_object _ -> "Pexp_object" | Pexp_newtype _ -> "Pexp_newtype"
  | Pexp_pack _ -> "Pexp_pack" | Pexp_open _ -> "Pexp_open" | Pexp_letop _ -> "Pexp_letop"
  | Pexp_extension _ -> "Pexp_extension" | Pexp_unreachable -> "Pexp_unreachable"

let parse file =
  let channel = open_in_bin file in
  let lexbuf = Lexing.from_channel channel in
  Location.init lexbuf file;
  let tree = Fun.protect ~finally:(fun () -> close_in channel) (fun () -> Parse.implementation lexbuf) in
  let nodes = ref [] and names = ref [] and applications = ref [] and coverage = ref [] in
  let cover kind loc metadata = obj ["constructor",str kind; "span",span loc; "metadata",string_of_bool metadata] in
  let add path kind loc metadata =
    nodes := obj ["path",str path; "constructor",str kind; "span",span loc; "metadata",string_of_bool metadata] :: !nodes;
    if String.starts_with ~prefix:"Pexp_" kind || String.starts_with ~prefix:"Ppat_" kind then
      coverage := cover kind loc metadata :: !coverage
  in
  let name p f namespace role text loc =
    names := obj ["owner",str p; "field",str f; "namespace",str namespace;
                  "role",str role; "name",str text; "span",span loc] :: !names
  in
  let use p f ns l = name p f ns "use" (lid l.txt) l.loc in
  let bind p f ns l = name p f ns "binding" l.txt l.loc in
  let list p f visit xs = List.iteri (fun i x -> visit (element p f i) x) xs in
  let opt p f visit = Option.iter (visit (field p f)) in
  let rec attrs p xs = list p "attribute" (fun p a ->
    add p "attribute" a.attr_loc true;
    name p "name" "metadata" "attribute" a.attr_name.txt a.attr_name.loc;
    payload (field p "payload") a.attr_payload) xs
  and payload p = function
    | PStr xs -> structure p true xs
    | PTyp t -> typ (field p "type") true t
    | PPat (q,e) -> pat (field p "pattern") true q; opt p "guard" (fun p -> expr p true) e
    | PSig _ -> failwith "UNREGISTERED_FORM: metadata signature"
  and extension p (n,v) = name p "extension" "metadata" "extension" n.txt n.loc; payload (field p "payload") v
  and pat p meta q =
    add p (pat_kind q) q.ppat_loc meta;
    attrs p q.ppat_attributes;
    match q.ppat_desc with
    | Ppat_any | Ppat_constant _ | Ppat_interval _ -> ()
    | Ppat_var n -> bind p "name" "value" n
    | Ppat_alias (q,n) -> pat (field p "pattern") meta q; bind p "alias" "value" n
    | Ppat_tuple qs | Ppat_array qs -> list p "element" (fun p -> pat p meta) qs
    | Ppat_construct (n,qs) -> use p "constructor" "constructor" n;
        Option.iter (fun (ts,q) -> list p "existential" (fun p n -> bind p "name" "type" n) ts;
          pat (field p "argument") meta q) qs
    | Ppat_variant (_,q) -> opt p "argument" (fun p -> pat p meta) q
    | Ppat_record (qs,_) -> list p "field" (fun p (n,q) -> use p "label" "record_label" n; pat (field p "pattern") meta q) qs
    | Ppat_or (a,b) -> pat (field p "left") meta a; pat (field p "right") meta b
    | Ppat_constraint (q,t) -> pat (field p "pattern") meta q; typ (field p "type") meta t
    | Ppat_type n -> use p "type" "type" n
    | Ppat_lazy q | Ppat_exception q -> pat (field p "pattern") meta q
    | Ppat_unpack n -> Option.iter (fun txt -> bind p "name" "module" {n with txt}) n.txt
    | Ppat_effect (q,k) -> pat (field p "effect") meta q; pat (field p "continuation") meta k
    | Ppat_extension e -> extension p e
    | Ppat_open (n,q) -> use p "module" "module" n; pat (field p "pattern") meta q
  and expr p meta e =
    add p (expr_kind e) e.pexp_loc meta; attrs p e.pexp_attributes;
    let ex f = expr (field p f) meta and pa f = pat (field p f) meta in
    match e.pexp_desc with
    | Pexp_ident n -> use p "identifier" "value" n
    | Pexp_constant _ | Pexp_unreachable -> ()
    | Pexp_let (_,bs,b) -> list p "binding" (fun p -> binding p meta) bs; ex "body" b
    | Pexp_function (ps,c,b) ->
        list p "parameter" (fun p q ->
          add p "function_param" q.pparam_loc meta;
          match q.pparam_desc with
          | Pparam_val (_,d,q) -> opt p "default" (fun p -> expr p meta) d; pat (field p "pattern") meta q
          | Pparam_newtype n -> bind p "name" "type" n) ps;
        Option.iter (function Pconstraint t -> typ (field p "constraint") meta t
          | Pcoerce (a,b) -> opt p "coercion_from" (fun p -> typ p meta) a; typ (field p "coercion_to") meta b) c;
        (match b with Pfunction_body b -> ex "body" b
         | Pfunction_cases (cs,_,ats) -> list p "case" (fun p -> case p meta) cs; attrs (field p "cases") ats)
    | Pexp_apply (fn,args) ->
        applications := obj ["path",str p; "callee",str (field p "callee"); "metadata",string_of_bool meta;
          "arguments",arr (List.mapi (fun i (l,_) -> obj ["position",string_of_int i;
            "label",label l; "expression",str (element p "argument" i)]) args)] :: !applications;
        ex "callee" fn; list p "argument" (fun p (_,x) -> expr p meta x) args
    | Pexp_match (x,cs) | Pexp_try (x,cs) -> ex "scrutinee" x; list p "case" (fun p -> case p meta) cs
    | Pexp_tuple xs | Pexp_array xs -> list p "element" (fun p -> expr p meta) xs
    | Pexp_construct (n,x) -> use p "constructor" "constructor" n; opt p "argument" (fun p -> expr p meta) x
    | Pexp_variant (_,x) -> opt p "argument" (fun p -> expr p meta) x
    | Pexp_record (fs,base) -> opt p "base" (fun p -> expr p meta) base;
        list p "field" (fun p (n,x) -> use p "label" "record_label" n; expr (field p "expression") meta x) fs
    | Pexp_field (x,n) -> ex "receiver" x; use p "label" "record_label" n
    | Pexp_setfield (x,n,v) -> ex "receiver" x; use p "label" "record_label" n; ex "value" v
    | Pexp_ifthenelse (c,a,b) -> ex "condition" c; ex "then" a; opt p "else" (fun p -> expr p meta) b
    | Pexp_sequence (a,b) -> ex "first" a; ex "second" b
    | Pexp_while (a,b) -> ex "condition" a; ex "body" b
    | Pexp_for (q,a,b,_,body) -> pa "pattern" q; ex "lower" a; ex "upper" b; ex "body" body
    | Pexp_constraint (x,t) -> ex "expression" x; typ (field p "type") meta t
    | Pexp_coerce (x,a,b) -> ex "expression" x; opt p "from" (fun p -> typ p meta) a; typ (field p "to") meta b
    | Pexp_send (x,n) -> ex "receiver" x; name p "method" "method" "use" n.txt n.loc
    | Pexp_new n -> use p "class" "class" n
    | Pexp_setinstvar (n,x) -> name p "variable" "instance_variable" "use" n.txt n.loc; ex "value" x
    | Pexp_override xs -> list p "field" (fun p (n,x) -> name p "variable" "instance_variable" "use" n.txt n.loc; expr (field p "value") meta x) xs
    | Pexp_assert x | Pexp_lazy x -> ex "expression" x
    | Pexp_poly (x,t) -> ex "expression" x; opt p "type" (fun p -> typ p meta) t
    | Pexp_newtype (n,x) -> bind p "name" "type" n; ex "body" x
    | Pexp_letop {let_; ands; body} ->
        list p "operator" (fun p b -> add p "binding_op" b.pbop_loc meta;
          name p "operator" "value" "use" b.pbop_op.txt b.pbop_op.loc;
          pat (field p "pattern") meta b.pbop_pat; expr (field p "rhs") meta b.pbop_exp) (let_::ands);
        ex "body" body
    | Pexp_extension e -> extension p e
    | Pexp_letmodule _ | Pexp_letexception _ | Pexp_object _ | Pexp_pack _ | Pexp_open _ ->
        failwith ("UNREGISTERED_FORM: " ^ expr_kind e)
  and case p meta c =
    add p "case" {c.pc_lhs.ppat_loc with loc_end=c.pc_rhs.pexp_loc.loc_end} meta;
    pat (field p "pattern") meta c.pc_lhs;
    opt p "guard" (fun p -> expr p meta) c.pc_guard; expr (field p "rhs") meta c.pc_rhs
  and binding p meta b =
    add p "value_binding" b.pvb_loc meta; attrs p b.pvb_attributes;
    pat (field p "pattern") meta b.pvb_pat; expr (field p "rhs") meta b.pvb_expr
  and typ p meta t =
    let kind = match t.ptyp_desc with
      | Ptyp_any -> "Ptyp_any" | Ptyp_var _ -> "Ptyp_var" | Ptyp_arrow _ -> "Ptyp_arrow"
      | Ptyp_tuple _ -> "Ptyp_tuple" | Ptyp_constr _ -> "Ptyp_constr" | Ptyp_object _ -> "Ptyp_object"
      | Ptyp_class _ -> "Ptyp_class" | Ptyp_alias _ -> "Ptyp_alias" | Ptyp_variant _ -> "Ptyp_variant"
      | Ptyp_poly _ -> "Ptyp_poly" | Ptyp_package _ -> "Ptyp_package" | Ptyp_extension _ -> "Ptyp_extension"
      | Ptyp_open _ -> "Ptyp_open"
    in
    add p kind t.ptyp_loc meta; attrs p t.ptyp_attributes;
    match t.ptyp_desc with
    | Ptyp_any | Ptyp_var _ -> ()
    | Ptyp_constr (n,ts) -> use p "type" "type" n; list p "argument" (fun p -> typ p meta) ts
    | Ptyp_class (n,ts) -> use p "class_type" "class_type" n; list p "argument" (fun p -> typ p meta) ts
    | Ptyp_arrow (_,a,b) -> typ (field p "domain") meta a; typ (field p "range") meta b
    | Ptyp_tuple ts -> list p "element" (fun p -> typ p meta) ts
    | Ptyp_alias (t,_) | Ptyp_poly (_,t) -> typ (field p "type") meta t
    | Ptyp_package (n,ts) -> use p "module_type" "module_type" n;
        list p "constraint" (fun p (n,t) -> use p "type" "type" n; typ (field p "type") meta t) ts
    | Ptyp_extension e -> extension p e
    | Ptyp_open (n,t) -> use p "module" "module" n; typ (field p "type") meta t
    | Ptyp_object (fs,_) -> list p "field" (fun p f -> attrs p f.pof_attributes;
        match f.pof_desc with Otag (n,t) -> name p "method" "method" "binding" n.txt n.loc; typ (field p "type") meta t
          | Oinherit t -> typ (field p "inherit") meta t) fs
    | Ptyp_variant (fs,_,_) -> list p "row" (fun p f -> attrs p f.prf_attributes;
        match f.prf_desc with Rtag (_,_,ts) -> list p "argument" (fun p -> typ p meta) ts
          | Rinherit t -> typ (field p "inherit") meta t) fs
  and type_decl p meta d =
    add p "type_declaration" d.ptype_loc meta; bind p "name" "type" d.ptype_name;
    attrs p d.ptype_attributes;
    list p "parameter" (fun p (t,_) -> typ p meta t) d.ptype_params;
    opt p "manifest" (fun p -> typ p meta) d.ptype_manifest;
    list p "constraint" (fun p (a,b,_) -> typ (field p "left") meta a; typ (field p "right") meta b) d.ptype_cstrs;
    (match d.ptype_kind with Ptype_abstract | Ptype_open -> ()
     | Ptype_variant cs -> list p "constructor" (fun p c ->
         add p "constructor_declaration" c.pcd_loc meta; bind p "name" "constructor" c.pcd_name;
         attrs p c.pcd_attributes; arguments p meta c.pcd_args;
         opt p "result" (fun p -> typ p meta) c.pcd_res) cs
     | Ptype_record fs -> list p "field" (fun p -> label_decl p meta) fs)
  and arguments p meta = function
    | Pcstr_tuple ts -> list p "argument" (fun p -> typ p meta) ts
    | Pcstr_record fs -> list p "field" (fun p -> label_decl p meta) fs
  and label_decl p meta l =
    add p "label_declaration" l.pld_loc meta; bind p "name" "record_label" l.pld_name;
    typ (field p "type") meta l.pld_type; attrs p l.pld_attributes
  and extension_decl p meta e =
    add p "extension_constructor" e.pext_loc meta; bind p "name" "constructor" e.pext_name;
    attrs p e.pext_attributes;
    match e.pext_kind with
    | Pext_decl (_,args,result) -> arguments p meta args; opt p "result" (fun p -> typ p meta) result
    | Pext_rebind n -> use p "constructor" "constructor" n
  and structure p meta xs = list p "structure" (fun p i ->
    match i.pstr_desc with
    | Pstr_value (_,bs) -> add p "Pstr_value" i.pstr_loc meta; list p "binding" (fun p -> binding p meta) bs
    | Pstr_eval (e,ats) -> add p "Pstr_eval" i.pstr_loc meta; expr (field p "expression") meta e; attrs p ats
    | Pstr_attribute a -> add p "Pstr_attribute" i.pstr_loc meta; attrs p [a]
    | Pstr_type (_,ds) -> add p "Pstr_type" i.pstr_loc meta; list p "type" (fun p -> type_decl p meta) ds
    | Pstr_exception e -> add p "Pstr_exception" i.pstr_loc meta; extension_decl (field p "exception") meta e.ptyexn_constructor; attrs p e.ptyexn_attributes
    | Pstr_typext e -> add p "Pstr_typext" i.pstr_loc meta; use p "type" "type" e.ptyext_path;
        list p "constructor" (fun p -> extension_decl p meta) e.ptyext_constructors;
        list p "parameter" (fun p (t,_) -> typ p meta t) e.ptyext_params; attrs p e.ptyext_attributes
    | _ -> failwith "UNREGISTERED_FORM: structure item") xs
  in
  structure "" false tree;
  (* Separate stock iterator, including metadata, checks coverage multiplicity.
     This intentionally does not reuse the addressed traversal. *)
  let iterator_rows = ref [] and metadata = ref false in
  let base = Ast_iterator.default_iterator in
  let iterator = {base with
    expr = (fun self e -> iterator_rows := cover (expr_kind e) e.pexp_loc !metadata :: !iterator_rows; base.expr self e);
    pat = (fun self p -> iterator_rows := cover (pat_kind p) p.ppat_loc !metadata :: !iterator_rows; base.pat self p);
    attribute = (fun self a -> let old = !metadata in metadata := true; base.attribute self a; metadata := old);
    extension = (fun self e -> let old = !metadata in metadata := true; base.extension self e; metadata := old)} in
  iterator.structure iterator tree;
  print_endline (obj ["nodes",arr (List.rev !nodes); "names",arr (List.rev !names);
    "applications",arr (List.rev !applications); "addressed_coverage",arr (List.sort compare !coverage);
    "iterator_coverage",arr (List.sort compare !iterator_rows)])

(* Summaries are retained in CMTs. Keep every declaration from the source and
   every open; compiler-generated entries retain their actual ghost origin.
   No candidate-controlled name list filters or reconstructs an environment. *)
let environment source env =
  let row kind name loc = obj ["kind",str kind; "name",str name;
    "source",str loc.Location.loc_start.Lexing.pos_fname; "span",span loc] in
  let local kind id loc earlier =
    if loc.Location.loc_start.Lexing.pos_fname = source then earlier @ [row kind (Ident.name id) loc] else earlier
  in
  let rec walk = function
    | Env.Env_empty -> []
    | Env.Env_value (s,id,d) -> local "value" id d.Types.val_loc (walk s)
    | Env.Env_type (s,id,d) -> local "type" id d.Types.type_loc (walk s)
    | Env.Env_extension (s,id,d) -> local "constructor" id d.Types.ext_loc (walk s)
    | Env.Env_module (s,id,_,d) -> local "module" id d.Types.md_loc (walk s)
    | Env.Env_modtype (s,id,d) -> local "module_type" id d.Types.mtd_loc (walk s)
    | Env.Env_class (s,id,d) -> local "class" id d.Types.cty_loc (walk s)
    | Env.Env_cltype (s,id,d) -> local "class_type" id d.Types.clty_loc (walk s)
    | Env.Env_open (s,p) -> walk s @ [obj ["kind",str "open"; "path",str (Path.name p)]]
    | Env.Env_functor_arg (s,id) -> walk s @ [obj ["kind",str "functor_argument"; "name",str (Ident.name id)]]
    | Env.Env_constraints (s,_) | Env.Env_copy_types s | Env.Env_persistent (s,_)
    | Env.Env_value_unbound (s,_,_) | Env.Env_module_unbound (s,_,_) -> walk s
  in arr (walk (Env.summary env))

let typed file =
  let rows = ref [] in
  let observe constructor loc name path declaration env =
    rows := obj ["constructor",str constructor; "span",span loc; "name",str (lid name.txt);
      "token",span name.loc; "path",str (Path.name path); "declaration",located declaration;
      "environment",environment name.loc.Location.loc_start.Lexing.pos_fname env] :: !rows
  in
  let base = Tast_iterator.default_iterator in
  let iterator = {base with expr = (fun self e ->
    (match e.Typedtree.exp_desc with
     | Typedtree.Texp_ident (p,n,d) -> observe "Texp_ident" e.exp_loc n p d.Types.val_loc e.exp_env
     | Typedtree.Texp_letop {let_; ands; _} -> List.iter (fun b ->
         let n = b.Typedtree.bop_op_name in
         observe "binding_op" b.bop_loc {n with txt=Longident.Lident n.txt}
           b.bop_op_path b.bop_op_val.Types.val_loc e.exp_env) (let_::ands)
     | _ -> ()); base.expr self e)} in
  (match (Cmt_format.read_cmt file).cmt_annots with
   | Cmt_format.Implementation tree -> iterator.structure iterator tree
   | Cmt_format.Interface tree -> iterator.signature iterator tree
   | _ -> failwith "complete CMT/CMTI required");
  print_endline (arr (List.rev !rows))

let () = match Array.to_list Sys.argv with
  | [_; "parse"; file] -> parse file
  | [_; "typed"; file] -> typed file
  | _ -> failwith "usage: stage2_probe (parse|typed) path"
