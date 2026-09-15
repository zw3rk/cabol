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

let type_kind t = match t.ptyp_desc with
  | Ptyp_any -> "Ptyp_any" | Ptyp_var _ -> "Ptyp_var" | Ptyp_arrow _ -> "Ptyp_arrow"
  | Ptyp_tuple _ -> "Ptyp_tuple" | Ptyp_constr _ -> "Ptyp_constr" | Ptyp_object _ -> "Ptyp_object"
  | Ptyp_class _ -> "Ptyp_class" | Ptyp_alias _ -> "Ptyp_alias" | Ptyp_variant _ -> "Ptyp_variant"
  | Ptyp_poly _ -> "Ptyp_poly" | Ptyp_package _ -> "Ptyp_package" | Ptyp_extension _ -> "Ptyp_extension"
  | Ptyp_open _ -> "Ptyp_open"

let parse file =
  let channel = open_in_bin file in
  let lexbuf = Lexing.from_channel channel in
  Location.init lexbuf file;
  let tree = Fun.protect ~finally:(fun () -> close_in channel) (fun () ->
    if Filename.check_suffix file ".mli" then `Signature (Parse.interface lexbuf)
    else `Structure (Parse.implementation lexbuf)) in
  let nodes = ref [] and names = ref [] and applications = ref [] and coverage = ref [] and groups = ref [] in
  let node_paths = Hashtbl.create 128 in
  let cover kind loc metadata = obj ["constructor",str kind; "span",span loc; "metadata",string_of_bool metadata] in
  let add path kind loc metadata =
    if Hashtbl.mem node_paths path then failwith ("DUPLICATE_NODE_ADDRESS: " ^ path);
    Hashtbl.add node_paths path ();
    nodes := obj ["path",str path; "constructor",str kind; "span",span loc; "metadata",string_of_bool metadata] :: !nodes;
    if String.starts_with ~prefix:"Pexp_" kind || String.starts_with ~prefix:"Ppat_" kind || String.starts_with ~prefix:"Ptyp_" kind then
      coverage := cover kind loc metadata :: !coverage
  in
  let name p f namespace role text loc =
    names := (p,f,namespace,role,text,loc) :: !names
  in
  let use p f ns l = name p f ns "use" (lid l.txt) l.loc in
  let bind p f ns l = name p f ns "binding" l.txt l.loc in
  let list p f visit xs = List.iteri (fun i x -> visit (element p f i) x) xs in
  let opt p f visit = Option.iter (visit (field p f)) in
  let group p meta recursive patterns named =
    groups := obj ["owner",str p; "metadata",string_of_bool meta; "recursive",string_of_bool recursive;
      "patterns",arr (List.map str patterns);
      "names",arr (List.map (fun (p,f) -> obj ["owner",str p; "field",str f]) named)] :: !groups
  in
  let binding_patterns p bs = List.mapi (fun i _ -> element p "binding" i ^ "/pattern") bs in
  let rec attrs p xs = list p "attribute" (fun p a ->
    add p "attribute" a.attr_loc true;
    name p "name" "metadata" "attribute" a.attr_name.txt a.attr_name.loc;
    payload (field p "payload") a.attr_payload) xs
  and payload p = function
    | PStr xs -> structure p true xs
    | PTyp t -> typ (field p "type") true t
    | PPat (q,e) -> pat (field p "pattern") true q; opt p "guard" (fun p -> expr p true) e
    | PSig xs -> signature p true xs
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
    | Pexp_let (flag,bs,b) -> group p meta (flag=Recursive) (binding_patterns p bs) [];
        list p "binding" (fun p -> binding p meta) bs; ex "body" b
    | Pexp_function (ps,c,b) ->
        list p "parameter" (fun p q ->
          add p "function_param" q.pparam_loc meta;
          match q.pparam_desc with
          | Pparam_val (_,d,q) -> group p meta false [field p "pattern"] [];
              opt p "default" (fun p -> expr p meta) d; pat (field p "pattern") meta q
          | Pparam_newtype n -> group p meta false [] [p,"name"]; bind p "name" "type" n) ps;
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
    | Pexp_for (q,a,b,_,body) -> group p meta false [field p "pattern"] [];
        pa "pattern" q; ex "lower" a; ex "upper" b; ex "body" body
    | Pexp_constraint (x,t) -> ex "expression" x; typ (field p "type") meta t
    | Pexp_coerce (x,a,b) -> ex "expression" x; opt p "from" (fun p -> typ p meta) a; typ (field p "to") meta b
    | Pexp_send (x,n) -> ex "receiver" x; name p "method" "method" "use" n.txt n.loc
    | Pexp_new n -> use p "class" "class" n
    | Pexp_setinstvar (n,x) -> name p "variable" "instance_variable" "use" n.txt n.loc; ex "value" x
    | Pexp_override xs -> list p "field" (fun p (n,x) -> name p "variable" "instance_variable" "use" n.txt n.loc; expr (field p "value") meta x) xs
    | Pexp_assert x | Pexp_lazy x -> ex "expression" x
    | Pexp_poly (x,t) -> ex "expression" x; opt p "type" (fun p -> typ p meta) t
    | Pexp_newtype (n,x) -> group p meta false [] [p,"name"]; bind p "name" "type" n; ex "body" x
    | Pexp_letop {let_; ands; body} ->
        group p meta false (List.mapi (fun i _ -> element p "operator" i ^ "/pattern") (let_::ands)) [];
        list p "operator" (fun p b -> add p "binding_op" b.pbop_loc meta;
          name p "operator" "value" "use" b.pbop_op.txt b.pbop_op.loc;
          pat (field p "pattern") meta b.pbop_pat; expr (field p "rhs") meta b.pbop_exp) (let_::ands);
        ex "body" body
    | Pexp_extension e -> extension p e
    | Pexp_letmodule (n,m,b) -> group p meta false [] [p,"name"];
        Option.iter (fun txt -> bind p "name" "module" {n with txt}) n.txt;
        mod_expr (field p "module") meta m; ex "body" b
    | Pexp_letexception (d,b) -> extension_decl (field p "exception") meta d; ex "body" b
    | Pexp_pack m -> mod_expr (field p "module") meta m
    | Pexp_open (o,b) -> open_decl (field p "open") meta o; ex "body" b
    | Pexp_object s -> class_structure p meta s
  and case p meta c =
    group p meta false [field p "pattern"] [];
    add p "case" {c.pc_lhs.ppat_loc with loc_end=c.pc_rhs.pexp_loc.loc_end} meta;
    pat (field p "pattern") meta c.pc_lhs;
    opt p "guard" (fun p -> expr p meta) c.pc_guard; expr (field p "rhs") meta c.pc_rhs
  and binding p meta b =
    add p "value_binding" b.pvb_loc meta; attrs p b.pvb_attributes;
    pat (field p "pattern") meta b.pvb_pat;
    Option.iter (function
      | Pvc_constraint {locally_abstract_univars; typ=t} ->
          if locally_abstract_univars <> [] then
            group p meta false [] (List.mapi (fun i _ -> p, "constraint/univar/" ^ string_of_int i ^ "/name") locally_abstract_univars);
          list (field p "constraint") "univar" (fun p n -> bind p "name" "type" n) locally_abstract_univars;
          typ (field p "constraint/type") meta t
      | Pvc_coercion {ground; coercion} ->
          opt (field p "constraint") "ground" (fun p -> typ p meta) ground;
          typ (field p "constraint/coercion") meta coercion) b.pvb_constraint;
    expr (field p "rhs") meta b.pvb_expr
  and typ p meta t =
    let kind = type_kind t in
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
  and mod_expr p meta m =
    attrs p m.pmod_attributes;
    let kind = match m.pmod_desc with
      | Pmod_ident _ -> "Pmod_ident" | Pmod_structure _ -> "Pmod_structure"
      | Pmod_functor _ -> "Pmod_functor" | Pmod_apply _ -> "Pmod_apply"
      | Pmod_apply_unit _ -> "Pmod_apply_unit" | Pmod_constraint _ -> "Pmod_constraint"
      | Pmod_unpack _ -> "Pmod_unpack" | Pmod_extension _ -> "Pmod_extension" in
    add p kind m.pmod_loc meta;
    match m.pmod_desc with
    | Pmod_ident n -> use p "identifier" "module" n
    | Pmod_structure xs -> structure p meta xs
    | Pmod_functor (parameter,b) -> functor_param (field p "parameter") meta m.pmod_loc parameter;
        mod_expr (field p "body") meta b
    | Pmod_apply (f,a) -> mod_expr (field p "functor") meta f; mod_expr (field p "argument") meta a
    | Pmod_apply_unit f -> mod_expr (field p "functor") meta f
    | Pmod_constraint (m,t) -> mod_expr (field p "expression") meta m; mod_type (field p "type") meta t
    | Pmod_unpack e -> expr (field p "expression") meta e
    | Pmod_extension e -> extension p e
  and mod_type p meta m =
    attrs p m.pmty_attributes;
    let kind = match m.pmty_desc with
      | Pmty_ident _ -> "Pmty_ident" | Pmty_signature _ -> "Pmty_signature"
      | Pmty_functor _ -> "Pmty_functor" | Pmty_with _ -> "Pmty_with"
      | Pmty_typeof _ -> "Pmty_typeof" | Pmty_extension _ -> "Pmty_extension" | Pmty_alias _ -> "Pmty_alias" in
    add p kind m.pmty_loc meta;
    match m.pmty_desc with
    | Pmty_ident n -> use p "module_type" "module_type" n
    | Pmty_alias n -> use p "module" "module" n
    | Pmty_signature xs -> signature p meta xs
    | Pmty_functor (parameter,b) -> functor_param (field p "parameter") meta m.pmty_loc parameter;
        mod_type (field p "body") meta b
    | Pmty_with (t,cs) -> mod_type (field p "type") meta t;
        list p "constraint" (fun p -> with_constraint p meta) cs
    | Pmty_typeof m -> mod_expr (field p "module") meta m
    | Pmty_extension e -> extension p e
  and functor_param p meta loc = function
    | Unit -> add p "functor_unit" loc meta
    | Named (n,t) -> add p "functor_named" {n.loc with loc_end=t.pmty_loc.loc_end} meta;
        group p meta false [] [p,"name"];
        Option.iter (fun txt -> bind p "name" "module" {n with txt}) n.txt;
        mod_type (field p "type") meta t
  and with_constraint p meta c =
    match c with
    | Pwith_type (n,d) | Pwith_typesubst (n,d) ->
        add p (match c with Pwith_type _ -> "Pwith_type" | _ -> "Pwith_typesubst")
          {n.loc with loc_end=d.ptype_loc.loc_end} meta;
        use p "type" "type" n; type_decl (field p "declaration") meta d
    | Pwith_module (a,b) | Pwith_modsubst (a,b) ->
        add p (match c with Pwith_module _ -> "Pwith_module" | _ -> "Pwith_modsubst")
          {a.loc with loc_end=b.loc.loc_end} meta;
        use p "formal" "module" a; use p "actual" "module" b
    | Pwith_modtype (n,t) | Pwith_modtypesubst (n,t) ->
        add p (match c with Pwith_modtype _ -> "Pwith_modtype" | _ -> "Pwith_modtypesubst")
          {n.loc with loc_end=t.pmty_loc.loc_end} meta;
        use p "module_type" "module_type" n; mod_type (field p "type") meta t
  and mod_binding p meta b =
    add p "module_binding" b.pmb_loc meta;
    Option.iter (fun txt -> bind p "name" "module" {b.pmb_name with txt}) b.pmb_name.txt;
    mod_expr (field p "body") meta b.pmb_expr; attrs p b.pmb_attributes
  and mod_declaration p meta d =
    add p "module_declaration" d.pmd_loc meta;
    Option.iter (fun txt -> bind p "name" "module" {d.pmd_name with txt}) d.pmd_name.txt;
    mod_type (field p "type") meta d.pmd_type; attrs p d.pmd_attributes
  and modtype_decl p meta d =
    add p "module_type_declaration" d.pmtd_loc meta; bind p "name" "module_type" d.pmtd_name;
    opt p "type" (fun p -> mod_type p meta) d.pmtd_type; attrs p d.pmtd_attributes
  and open_decl p meta o =
    add p "open_declaration" o.popen_loc meta; attrs p o.popen_attributes;
    mod_expr (field p "module") meta o.popen_expr
  and open_desc p meta o =
    add p "open_description" o.popen_loc meta; attrs p o.popen_attributes;
    use p "module" "module" o.popen_expr
  and value_desc p meta d =
    add p "value_description" d.pval_loc meta; bind p "name" "value" d.pval_name;
    typ (field p "type") meta d.pval_type; attrs p d.pval_attributes
  and class_expr p meta c =
    let kind = match c.pcl_desc with
      | Pcl_constr _ -> "Pcl_constr" | Pcl_structure _ -> "Pcl_structure" | Pcl_fun _ -> "Pcl_fun"
      | Pcl_apply _ -> "Pcl_apply" | Pcl_let _ -> "Pcl_let" | Pcl_constraint _ -> "Pcl_constraint"
      | Pcl_extension _ -> "Pcl_extension" | Pcl_open _ -> "Pcl_open" in
    add p kind c.pcl_loc meta; attrs p c.pcl_attributes;
    match c.pcl_desc with
    | Pcl_constr (n,ts) -> use p "class" "class" n; list p "argument" (fun p -> typ p meta) ts
    | Pcl_structure s -> class_structure p meta s
    | Pcl_fun (_,d,q,b) -> group p meta false [field p "pattern"] [];
        opt p "default" (fun p -> expr p meta) d; pat (field p "pattern") meta q;
        class_expr (field p "body") meta b
    | Pcl_apply (f,args) -> class_expr (field p "callee") meta f;
        list p "argument" (fun p (_,e) -> expr p meta e) args
    | Pcl_let (flag,bs,b) -> group p meta (flag=Recursive) (binding_patterns p bs) [];
        list p "binding" (fun p -> binding p meta) bs; class_expr (field p "body") meta b
    | Pcl_constraint (c,t) -> class_expr (field p "expression") meta c; class_type (field p "type") meta t
    | Pcl_open (o,c) -> open_desc (field p "open") meta o; class_expr (field p "body") meta c
    | Pcl_extension e -> extension p e
  and class_structure p meta s =
    group p meta false [field p "self"] [];
    pat (field p "self") meta s.pcstr_self;
    list p "field" (fun p f ->
      let kind = match f.pcf_desc with
        | Pcf_inherit _ -> "Pcf_inherit" | Pcf_val _ -> "Pcf_val" | Pcf_method _ -> "Pcf_method"
        | Pcf_constraint _ -> "Pcf_constraint" | Pcf_initializer _ -> "Pcf_initializer"
        | Pcf_attribute _ -> "Pcf_attribute" | Pcf_extension _ -> "Pcf_extension" in
      add p kind f.pcf_loc meta; attrs p f.pcf_attributes;
      match f.pcf_desc with
      | Pcf_inherit (_,c,n) -> class_expr (field p "class") meta c; Option.iter (bind p "alias" "value") n
      | Pcf_val (n,_,k) -> bind p "name" "instance_variable" n; class_field_kind p meta k
      | Pcf_method (n,_,k) -> bind p "name" "method" n; class_field_kind p meta k
      | Pcf_constraint (a,b) -> typ (field p "left") meta a; typ (field p "right") meta b
      | Pcf_initializer e -> expr (field p "expression") meta e
      | Pcf_attribute a -> attrs p [a]
      | Pcf_extension e -> extension p e) s.pcstr_fields
  and class_field_kind p meta = function
    | Cfk_virtual t -> typ (field p "type") meta t
    | Cfk_concrete (_,e) -> expr (field p "value") meta e
  and class_type p meta c =
    let kind = match c.pcty_desc with Pcty_constr _ -> "Pcty_constr" | Pcty_signature _ -> "Pcty_signature"
      | Pcty_arrow _ -> "Pcty_arrow" | Pcty_extension _ -> "Pcty_extension" | Pcty_open _ -> "Pcty_open" in
    add p kind c.pcty_loc meta; attrs p c.pcty_attributes;
    match c.pcty_desc with
    | Pcty_constr (n,ts) -> use p "class_type" "class_type" n; list p "argument" (fun p -> typ p meta) ts
    | Pcty_arrow (_,t,c) -> typ (field p "argument") meta t; class_type (field p "body") meta c
    | Pcty_open (o,c) -> open_desc (field p "open") meta o; class_type (field p "body") meta c
    | Pcty_extension e -> extension p e
    | Pcty_signature s -> typ (field p "self") meta s.pcsig_self;
        list p "field" (fun p f -> attrs p f.pctf_attributes;
          let kind = match f.pctf_desc with Pctf_inherit _ -> "Pctf_inherit" | Pctf_val _ -> "Pctf_val"
            | Pctf_method _ -> "Pctf_method" | Pctf_constraint _ -> "Pctf_constraint" | Pctf_attribute _ -> "Pctf_attribute"
            | Pctf_extension _ -> "Pctf_extension" in
          add p kind f.pctf_loc meta;
          match f.pctf_desc with
          | Pctf_inherit c -> class_type (field p "inherit") meta c
          | Pctf_val (n,_,_,t) -> bind p "name" "instance_variable" n; typ (field p "type") meta t
          | Pctf_method (n,_,_,t) -> bind p "name" "method" n; typ (field p "type") meta t
          | Pctf_constraint (a,b) -> typ (field p "left") meta a; typ (field p "right") meta b
          | Pctf_attribute a -> attrs p [a]
          | Pctf_extension e -> extension p e) s.pcsig_fields
  and class_decl p meta d =
    add p "class_declaration" d.pci_loc meta; bind p "name" "class" d.pci_name;
    list p "parameter" (fun p (t,_) -> typ p meta t) d.pci_params;
    class_expr (field p "body") meta d.pci_expr; attrs p d.pci_attributes
  and class_type_decl p meta d =
    add p "class_type_declaration" d.pci_loc meta; bind p "name" "class_type" d.pci_name;
    list p "parameter" (fun p (t,_) -> typ p meta t) d.pci_params;
    class_type (field p "type") meta d.pci_expr; attrs p d.pci_attributes
  and signature p meta xs = list p "signature" (fun p i ->
    let kind = match i.psig_desc with
      | Psig_value _ -> "Psig_value" | Psig_type _ -> "Psig_type" | Psig_typesubst _ -> "Psig_typesubst"
      | Psig_typext _ -> "Psig_typext" | Psig_exception _ -> "Psig_exception" | Psig_module _ -> "Psig_module"
      | Psig_modsubst _ -> "Psig_modsubst" | Psig_recmodule _ -> "Psig_recmodule" | Psig_modtype _ -> "Psig_modtype"
      | Psig_modtypesubst _ -> "Psig_modtypesubst" | Psig_open _ -> "Psig_open" | Psig_include _ -> "Psig_include"
      | Psig_class _ -> "Psig_class" | Psig_class_type _ -> "Psig_class_type" | Psig_attribute _ -> "Psig_attribute"
      | Psig_extension _ -> "Psig_extension" in
    add p kind i.psig_loc meta;
    match i.psig_desc with
    | Psig_value d -> value_desc (field p "value") meta d
    | Psig_type (_,ds) | Psig_typesubst ds -> list p "type" (fun p -> type_decl p meta) ds
    | Psig_module d -> mod_declaration (field p "module") meta d
    | Psig_recmodule ds -> list p "module" (fun p -> mod_declaration p meta) ds
    | Psig_modtype d | Psig_modtypesubst d -> modtype_decl (field p "module_type") meta d
    | Psig_modsubst d -> bind p "name" "module" d.pms_name; use p "manifest" "module" d.pms_manifest; attrs p d.pms_attributes
    | Psig_open o -> open_desc (field p "open") meta o
    | Psig_include i -> add (field p "include") "include_description" i.pincl_loc meta;
        mod_type (field p "include/type") meta i.pincl_mod; attrs p i.pincl_attributes
    | Psig_attribute a -> attrs p [a]
    | Psig_extension (e,ats) -> extension p e; attrs p ats
    | Psig_exception e -> extension_decl (field p "exception") meta e.ptyexn_constructor; attrs p e.ptyexn_attributes
    | Psig_typext e -> use p "type" "type" e.ptyext_path;
        list p "constructor" (fun p -> extension_decl p meta) e.ptyext_constructors;
        list p "parameter" (fun p (t,_) -> typ p meta t) e.ptyext_params; attrs p e.ptyext_attributes
    | Psig_class ds | Psig_class_type ds -> list p "class" (fun p -> class_type_decl p meta) ds) xs
  and structure p meta xs = list p "structure" (fun p i ->
    match i.pstr_desc with
    | Pstr_value (flag,bs) -> add p "Pstr_value" i.pstr_loc meta;
        group p meta (flag=Recursive) (binding_patterns p bs) [];
        list p "binding" (fun p -> binding p meta) bs
    | Pstr_eval (e,ats) -> add p "Pstr_eval" i.pstr_loc meta; expr (field p "expression") meta e; attrs p ats
    | Pstr_attribute a -> add p "Pstr_attribute" i.pstr_loc meta; attrs p [a]
    | Pstr_type (_,ds) -> add p "Pstr_type" i.pstr_loc meta; list p "type" (fun p -> type_decl p meta) ds
    | Pstr_exception e -> add p "Pstr_exception" i.pstr_loc meta;
        group p meta false [] [field p "exception","name"];
        extension_decl (field p "exception") meta e.ptyexn_constructor; attrs p e.ptyexn_attributes
    | Pstr_typext e -> add p "Pstr_typext" i.pstr_loc meta; use p "type" "type" e.ptyext_path;
        list p "constructor" (fun p -> extension_decl p meta) e.ptyext_constructors;
        list p "parameter" (fun p (t,_) -> typ p meta t) e.ptyext_params; attrs p e.ptyext_attributes
    | Pstr_module b -> add p "Pstr_module" i.pstr_loc meta; mod_binding (field p "module") meta b
    | Pstr_recmodule bs -> add p "Pstr_recmodule" i.pstr_loc meta; list p "module" (fun p -> mod_binding p meta) bs
    | Pstr_modtype d -> add p "Pstr_modtype" i.pstr_loc meta; modtype_decl (field p "module_type") meta d
    | Pstr_open o -> add p "Pstr_open" i.pstr_loc meta; open_decl (field p "open") meta o
    | Pstr_include i -> add p "Pstr_include" i.pincl_loc meta;
        add (field p "include") "include_declaration" i.pincl_loc meta;
        mod_expr (field p "include/module") meta i.pincl_mod; attrs p i.pincl_attributes
    | Pstr_primitive d -> add p "Pstr_primitive" i.pstr_loc meta; value_desc (field p "value") meta d
    | Pstr_extension (e,ats) -> add p "Pstr_extension" i.pstr_loc meta; extension p e; attrs p ats
    | Pstr_class ds -> add p "Pstr_class" i.pstr_loc meta; list p "class" (fun p -> class_decl p meta) ds
    | Pstr_class_type ds -> add p "Pstr_class_type" i.pstr_loc meta; list p "class_type" (fun p -> class_type_decl p meta) ds) xs
  in
  (match tree with `Structure xs -> structure "" false xs | `Signature xs -> signature "" false xs);
  (* Separate stock iterator, including metadata, checks coverage multiplicity.
     This intentionally does not reuse the addressed traversal. *)
  let iterator_rows = ref [] and metadata = ref false in
  let base = Ast_iterator.default_iterator in
  let iterator = {base with
    expr = (fun self e -> iterator_rows := cover (expr_kind e) e.pexp_loc !metadata :: !iterator_rows; base.expr self e);
    pat = (fun self p -> iterator_rows := cover (pat_kind p) p.ppat_loc !metadata :: !iterator_rows; base.pat self p);
    typ = (fun self t -> iterator_rows := cover (type_kind t) t.ptyp_loc !metadata :: !iterator_rows; base.typ self t);
    attribute = (fun self a -> let old = !metadata in metadata := true; base.attribute self a; metadata := old);
    extension = (fun self e -> let old = !metadata in metadata := true; base.extension self e; metadata := old)} in
  (match tree with `Structure xs -> iterator.structure iterator xs | `Signature xs -> iterator.signature iterator xs);
  (* A located name in a tuple/list field belongs to the containing AST node.
     Retain all intervening structural field/index edges; never invent a node
     for the identifier field or the tuple carrying it. *)
  let rec containing_node p f =
    if Hashtbl.mem node_paths p then p,f
    else match String.rindex_opt p '/' with
      | None -> failwith ("NO_CONTAINING_NODE: " ^ p)
      | Some i -> containing_node (String.sub p 0 i)
          (String.sub p (i+1) (String.length p-i-1) ^ "/" ^ f)
  in
  let names = List.rev_map (fun (p,f,namespace,role,text,loc) ->
    let p,f = containing_node p f in
    obj ["owner",str p; "field",str f; "namespace",str namespace;
         "role",str role; "name",str text; "span",span loc]) !names in
  print_endline (obj ["nodes",arr (List.rev !nodes); "names",arr names; "groups",arr (List.rev !groups);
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

let uid = function
  | Shape.Uid.Predef name -> obj ["kind",str "Predef"; "name",str name]
  | Shape.Uid.Item {comp_unit; id; from} -> obj ["kind",str "Item"; "unit",str comp_unit;
      "index",string_of_int id; "from",str (match from with Unit_info.Intf -> "interface" | Unit_info.Impl -> "implementation")]
  | Shape.Uid.Compilation_unit name -> obj ["kind",str "CompilationUnit"; "name",str name]
  | Shape.Uid.Internal -> obj ["kind",str "Internal"]

let compiler_ident id = obj ["name",str (Ident.name id); "is_predef",string_of_bool (Ident.is_predef id);
  "unique_name_observation",str (Ident.unique_name id); "persistent",string_of_bool (Ident.persistent id)]
let rec compiler_path = function
  | Path.Pident id -> obj ["kind",str "Pident"; "ident",compiler_ident id]
  | Path.Pdot (p,name) -> obj ["kind",str "Pdot"; "prefix",compiler_path p; "name",str name]
  | Path.Papply (p,q) -> obj ["kind",str "Papply"; "functor",compiler_path p; "argument",compiler_path q]
  | p -> obj ["kind",str "Pextra_ty"; "observation",str (Path.name p)]
let descriptor_key namespace name = obj ["namespace",str namespace; "name",str name]
let predef_types, predef_exceptions = Predef.build_initial_env
  (fun id d (ts,xs) -> (ts @ [id,d],xs)) (fun id d (ts,xs) -> (ts,xs @ [id,d])) ([],[])
let predef_constructors = List.concat_map (fun (id,d) ->
  Datarepr.constructors_of_type ~current_unit:None (Path.Pident id) d) predef_types
let predefined_key namespace observed_uid =
  let candidates = if namespace="type" then List.map (fun (id,d) -> id,d.Types.type_uid) predef_types
    else List.map (fun (id,d) -> id,d.Types.cstr_uid) predef_constructors @
         List.map (fun (id,d) -> id,d.Types.ext_uid) predef_exceptions in
  match List.filter (fun (id,u) -> Ident.is_predef id && Shape.Uid.equal u observed_uid &&
    match u with Shape.Uid.Predef _ -> true | _ -> false) candidates with
  | [id,_] -> descriptor_key namespace (Ident.name id)
  | [] -> "null"
  | _ -> failwith "PREDEFINED_IDENTITY_AMBIGUOUS"
let type_shape d = obj ["kind",str "Type"; "arity",string_of_int d.Types.type_arity;
  "form",str (match d.type_kind with Types.Type_abstract _ -> "Abstract" | Types.Type_variant _ -> "Variant"
    | Types.Type_record _ -> "Record" | Types.Type_open -> "Open")]
let constructor_parent d = match Types.get_desc d.Types.cstr_res with
  | Types.Tconstr (p,_,_) -> p | _ -> failwith "CONSTRUCTOR_PARENT_REQUIRED"
let constructor_shape ?(extension_kind="ExtensionConstructor") d =
  let parent = constructor_parent d in
  let tag = match d.cstr_tag with
    | Types.Cstr_constant n -> obj ["kind",str "Constant"; "index",string_of_int n]
    | Types.Cstr_block n -> obj ["kind",str "Block"; "index",string_of_int n]
    | Types.Cstr_unboxed -> obj ["kind",str "Unboxed"]
    | Types.Cstr_extension (p,c) -> obj ["kind",str "Extension"; "path",compiler_path p; "constant",string_of_bool c] in
  obj ["kind",str (match d.cstr_tag with Types.Cstr_extension _ -> extension_kind | _ -> "Constructor");
    "parent_path",compiler_path parent; "arity",string_of_int d.cstr_arity; "tag",tag;
    "constants",string_of_int d.cstr_consts; "nonconstants",string_of_int d.cstr_nonconsts;
    "generalized",string_of_bool d.cstr_generalized; "private",string_of_bool (d.cstr_private=Private)]
let type_identity p d =
  let key = match p with Path.Pident id when Ident.is_predef id ->
      (match List.filter (fun (other,pre) -> Ident.same id other && Shape.Uid.equal d.Types.type_uid pre.Types.type_uid &&
        type_shape d=type_shape pre) predef_types with
       | [id,_] -> descriptor_key "type" (Ident.name id)
       | _ -> failwith "PREDEFINED_TYPE_IDENTITY")
    | _ -> "null" in
  obj ["uid",uid d.Types.type_uid; "path",compiler_path p; "predefined_key",key; "descriptor",type_shape d]
let constructor_identity ~parent_uid d =
  let key = predefined_key "constructor" d.Types.cstr_uid in
  if key <> "null" then (
    let candidates = predef_constructors @ List.map (fun (id,ext) ->
      id,Datarepr.extension_descr ~current_unit:None (Path.Pident id) ext) predef_exceptions in
    match List.filter (fun (id,pre) -> Ident.is_predef id && Shape.Uid.equal d.cstr_uid pre.Types.cstr_uid &&
      Path.same (constructor_parent d) (constructor_parent pre) && Types.equal_tag d.cstr_tag pre.cstr_tag &&
      constructor_shape d=constructor_shape pre) candidates with
    | [_] -> () | _ -> failwith "PREDEFINED_CONSTRUCTOR_IDENTITY");
  obj ["uid",uid d.Types.cstr_uid; "parent_uid",uid parent_uid;
       "predefined_key",key; "descriptor",constructor_shape d]
let predefined () =
  let entry namespace id u location descriptor =
    if not (Ident.is_predef id) || (match u with Shape.Uid.Predef _ -> false | _ -> true) then failwith "PREDEFINED_IDENTITY_REQUIRED";
    obj ["key",descriptor_key namespace (Ident.name id); "ident",compiler_ident id; "uid",uid u;
         "location",located location; "descriptor",descriptor] in
  let types = List.map (fun (id,d) -> entry "type" id d.Types.type_uid d.type_loc (type_shape d)) predef_types in
  let constructors = List.map (fun (id,d) -> entry "constructor" id d.Types.cstr_uid d.cstr_loc (constructor_shape d)) predef_constructors in
  let exceptions = List.map (fun (id,d) -> let c=Datarepr.extension_descr ~current_unit:None (Path.Pident id) d in
    entry "constructor" id d.Types.ext_uid d.ext_loc (constructor_shape ~extension_kind:"Exception" c)) predef_exceptions in
  print_endline (arr (types @ constructors @ exceptions))

let typed ?(only_bindings=false) file =
  Compmisc.init_path ();
  let tree = (Cmt_format.read_cmt file).cmt_annots in
  let walk iterator = match tree with
    | Cmt_format.Implementation tree -> iterator.Tast_iterator.structure iterator tree
    | Cmt_format.Interface tree -> iterator.Tast_iterator.signature iterator tree
    | _ -> failwith "complete CMT/CMTI required" in
  let base = Tast_iterator.default_iterator in
  let bindings = ref [] in
  let binding namespace id name =
    bindings := (namespace,id,obj ["namespace",str namespace; "name",str name.txt;
      "source",str name.loc.Location.loc_start.Lexing.pos_fname; "span",span name.loc]) :: !bindings in
  let collect_pattern : type k. Tast_iterator.iterator -> k Typedtree.general_pattern -> unit = fun self p ->
    (* The compiler can represent an unpack binder as an alias, not a variable.
       Its explicit unpack annotation identifies the source module namespace. *)
    let is_unpack extra = List.exists (function Typedtree.Tpat_unpack,_,_ -> true | _ -> false) extra in
    let namespace = if is_unpack p.Typedtree.pat_extra then "module" else "value" in
    (match p.Typedtree.pat_desc with
     | Typedtree.Tpat_var (id,n,_) -> binding namespace id n
     | Typedtree.Tpat_alias (child,id,n,_) ->
         binding (if is_unpack child.pat_extra then "module" else namespace) id n
     | Typedtree.Tpat_construct (_,_,_,Some (ids,_)) -> List.iter (fun n ->
         binding "type" n.txt {n with txt=Ident.name n.txt}) ids
     | _ -> ()); base.pat self p in
  let collect_case : type k. Tast_iterator.iterator -> k Typedtree.case -> unit = fun self c ->
    (* Effect continuations are stored separately from the Typedtree pattern.
       Read their own compiler identifier and descriptor, never a name match. *)
    Option.iter (fun id ->
      let env = Envaux.env_of_only_summary c.c_rhs.exp_env in
      let descriptor = Env.find_value (Path.Pident id) env in
      binding "value" id {Location.txt=Ident.name id; loc=descriptor.Types.val_loc}) c.c_cont;
    base.case self c in
  walk {base with pat=collect_pattern; case=collect_case; expr=(fun self e ->
    (match e.Typedtree.exp_desc with
     | Typedtree.Texp_for (id,p,_,_,_,_) ->
         (match p.ppat_desc with Ppat_var n -> binding "value" id n | _ -> failwith "FOR_VARIABLE_PATTERN")
     | _ -> ()); base.expr self e)};
  if only_bindings then (
    let remaining = ref (List.rev !bindings) in
    let groups = ref [] in
    while !remaining <> [] do
      let namespace,id,_ = List.hd !remaining in
      let same,rest = List.partition (fun (ns,other,_) -> ns=namespace && Ident.same id other) !remaining in
      groups := arr (List.map (fun (_,_,row) -> row) same) :: !groups; remaining := rest
    done;
    print_endline (arr (List.rev !groups))) else (
  let occurrences namespace = function
    | Path.Pident id -> arr (List.filter_map (fun (space,other,row) ->
        if space=namespace && Ident.same id other then Some row else None) (List.rev !bindings))
    | Path.Pdot _ | Path.Papply _ | Path.Pextra_ty _ -> "[]" in
  let rows = ref [] in
  let emit ?(identity="null") namespace constructor loc name path declaration env binding_occurrences =
    rows := obj ["constructor",str constructor; "span",span loc; "name",str (lid name.txt);
      "token",span name.loc; "path",path; "declaration",located declaration;
      "namespace",str namespace; "identity",identity;
      "binding_occurrences",binding_occurrences;
      "environment",environment name.loc.Location.loc_start.Lexing.pos_fname env] :: !rows
  in
  let observe ?(namespace="value") ?(identity="null") constructor loc name path declaration env =
    emit ~identity namespace constructor loc name (str (Path.name path)) declaration env (occurrences namespace path) in
  let descriptor ?(identity="null") namespace constructor loc name declaration env =
    emit ~identity namespace constructor loc name "null" declaration env "[]" in
  let restored env = Envaux.env_of_only_summary env in
  let constructor_identity env d = constructor_identity
      ~parent_uid:(Env.find_type (constructor_parent d) (restored env)).Types.type_uid d in
  let observe_pattern : type k. Tast_iterator.iterator -> k Typedtree.general_pattern -> unit = fun self p ->
    (match p.Typedtree.pat_desc with
     | Typedtree.Tpat_construct (n,d,_,_) -> descriptor ~identity:(constructor_identity p.pat_env d) "constructor" "Tpat_construct" p.pat_loc n d.Types.cstr_loc p.pat_env
     | Typedtree.Tpat_record (fields,_) -> List.iter (fun (n,d,_) ->
         descriptor "record_label" "Tpat_record" p.pat_loc n d.Types.lbl_loc p.pat_env) fields
     | _ -> ());
    List.iter (fun (extra,loc,_) -> match extra with
      | Typedtree.Tpat_type (path,n) -> observe ~namespace:"type" "Tpat_type" loc n path
          (Env.find_type path (restored p.pat_env)).Types.type_loc p.pat_env
      | Typedtree.Tpat_open (path,n,env) -> observe ~namespace:"module" "Tpat_open" loc n path
          (Env.find_module path (restored env)).Types.md_loc env
      | _ -> ()) p.pat_extra;
    base.pat self p in
  let iterator = {base with expr = (fun self e ->
    (match e.Typedtree.exp_desc with
     | Typedtree.Texp_ident (p,n,d) -> observe "Texp_ident" e.exp_loc n p d.Types.val_loc e.exp_env
     | Typedtree.Texp_letop {let_; ands; _} -> List.iter (fun b ->
         let n = b.Typedtree.bop_op_name in
         observe "binding_op" b.bop_loc {n with txt=Longident.Lident n.txt}
           b.bop_op_path b.bop_op_val.Types.val_loc e.exp_env) (let_::ands)
     | Typedtree.Texp_instvar (_,p,n) -> observe ~namespace:"instance_variable" "Texp_instvar" e.exp_loc
         {n with txt=Longident.Lident n.txt} p (Env.find_value p (restored e.exp_env)).Types.val_loc e.exp_env
     | Typedtree.Texp_new (p,n,d) -> observe ~namespace:"class" "Texp_new" e.exp_loc n p d.Types.cty_loc e.exp_env
     | Typedtree.Texp_construct (n,d,_) -> descriptor ~identity:(constructor_identity e.exp_env d) "constructor" "Texp_construct" e.exp_loc n d.Types.cstr_loc e.exp_env
     | Typedtree.Texp_field (_,n,d) -> descriptor "record_label" "Texp_field" e.exp_loc n d.Types.lbl_loc e.exp_env
     | Typedtree.Texp_setfield (_,n,d,_) -> descriptor "record_label" "Texp_setfield" e.exp_loc n d.Types.lbl_loc e.exp_env
     | Typedtree.Texp_record {fields;_} -> Array.iter (function
         | d,Typedtree.Overridden (n,_) -> descriptor "record_label" "Texp_record" e.exp_loc n d.Types.lbl_loc e.exp_env
         | _,Typedtree.Kept _ -> ()) fields
     | _ -> ()); base.expr self e);
    pat=observe_pattern;
    module_expr = (fun self m ->
      (match m.Typedtree.mod_desc with
       | Typedtree.Tmod_ident (p,n) -> observe ~namespace:"module" "Tmod_ident" m.mod_loc n p
           (Env.find_module p (restored m.mod_env)).Types.md_loc m.mod_env
       | _ -> ()); base.module_expr self m);
    module_type = (fun self m ->
      (match m.Typedtree.mty_desc with
       | Typedtree.Tmty_ident (p,n) -> observe ~namespace:"module_type" "Tmty_ident" m.mty_loc n p
           (Env.find_modtype p (restored m.mty_env)).Types.mtd_loc m.mty_env
       | Typedtree.Tmty_alias (p,n) -> observe ~namespace:"module" "Tmty_alias" m.mty_loc n p
           (Env.find_module p (restored m.mty_env)).Types.md_loc m.mty_env
       | _ -> ()); base.module_type self m);
    typ = (fun self t ->
      (match t.Typedtree.ctyp_desc with
       | Typedtree.Ttyp_constr (p,n,_) -> observe ~namespace:"type" ~identity:(type_identity p (Env.find_type p (restored t.ctyp_env))) "Ttyp_constr" t.ctyp_loc n p
           (Env.find_type p (restored t.ctyp_env)).Types.type_loc t.ctyp_env
       | Typedtree.Ttyp_package k -> observe ~namespace:"module_type" "Ttyp_package" t.ctyp_loc k.pack_txt k.pack_path
           (Env.find_modtype k.pack_path (restored t.ctyp_env)).Types.mtd_loc t.ctyp_env
       | _ -> ()); base.typ self t)} in
  walk iterator;
  print_endline (arr (List.rev !rows)))

let interface_imports entries = arr (List.map (fun (name,digest) ->
  obj ["unit_name",str name; "interface_digest",(match digest with
    | None -> "null" | Some d -> str (Digest.to_hex d))]) entries)

let imports file =
  let cmi = Cmi_format.read_cmi file in
  let rows = ref [] in
  let add ?(identity="null") p namespace id loc shape = rows := obj ["path",str p; "namespace",str namespace;
    "name",str (Ident.name id); "origin",located loc; "shape",shape; "identity",identity] :: !rows in
  let rec signature p xs = List.iteri (fun i item ->
    let p = element p "signature" i in
    match item with
    | Types.Sig_value (id,d,_) ->
        let primitive = match d.Types.val_kind with Types.Val_prim q ->
          obj ["kind",str "Primitive"; "bytecode",str q.Primitive.prim_name; "native",str q.prim_native_name]
          | _ -> obj ["kind",str "Regular"] in
        add p "value" id d.val_loc primitive
    | Types.Sig_type (id,d,_,_) ->
        add ~identity:(type_identity (Path.Pident id) d) p "type" id d.Types.type_loc (obj ["kind",str "Type"]);
        List.iteri (fun index (id,c) -> add ~identity:(constructor_identity ~parent_uid:d.type_uid c)
          (element p "constructor" index) "constructor" id c.Types.cstr_loc (obj ["kind",str "Constructor"]))
          (Datarepr.constructors_of_type ~current_unit:None (Path.Pident id) d)
    | Types.Sig_typext (id,d,_,_) -> add p "constructor" id d.Types.ext_loc (obj ["kind",str "ExtensionConstructor"])
    | Types.Sig_module (id,_,d,_,_) -> add p "module" id d.Types.md_loc (shape d.md_type); module_type p d.md_type
    | Types.Sig_modtype (id,d,_) -> add p "module_type" id d.Types.mtd_loc
        (match d.mtd_type with None -> obj ["kind",str "Abstract"] | Some m -> shape m);
        Option.iter (module_type p) d.mtd_type
    | Types.Sig_class (id,d,_,_) -> add p "class" id d.Types.cty_loc (obj ["kind",str "Class"])
    | Types.Sig_class_type (id,d,_,_) -> add p "class_type" id d.Types.clty_loc (obj ["kind",str "ClassType"])) xs
  and shape = function
    | Types.Mty_ident p -> obj ["kind",str "Identifier"; "path",str (Path.name p)]
    | Types.Mty_alias p -> obj ["kind",str "Alias"; "path",str (Path.name p)]
    | Types.Mty_signature _ -> obj ["kind",str "Signature"]
    | Types.Mty_functor (Types.Unit,_) -> obj ["kind",str "UnitFunctor"]
    | Types.Mty_functor (Types.Named (id,_),_) -> obj ["kind",str "NamedFunctor";
        "parameter",(match id with None -> "null" | Some id -> str (Ident.name id))]
  and module_type p = function
    | Types.Mty_ident _ | Types.Mty_alias _ -> ()
    | Types.Mty_signature s -> signature p s
    | Types.Mty_functor (Types.Unit,result) -> module_type (field p "result") result
    | Types.Mty_functor (Types.Named (_,parameter),result) ->
        module_type (field p "parameter") parameter; module_type (field p "result") result
  in
  signature "" cmi.cmi_sign;
  let self_digest = match List.assoc cmi.cmi_name cmi.cmi_crcs with
    | Some digest -> Digest.to_hex digest | None -> failwith "CMI_SELF_DIGEST_REQUIRED" in
  print_endline (obj ["unit_name",str cmi.cmi_name; "interface_digest",str self_digest;
    "imports",interface_imports cmi.cmi_crcs; "descriptors",arr (List.rev !rows)])

let compilation file =
  let cmt = Cmt_format.read_cmt file in
  print_endline (obj ["unit_name",str cmt.cmt_modname; "imports",interface_imports cmt.cmt_imports])

let () = match Array.to_list Sys.argv with
  | [_; "predefined"] -> predefined ()
  | [_; "parse"; file] -> parse file
  | [_; "typed"; file] -> typed file
  | [_; "bindings"; file] -> typed ~only_bindings:true file
  | [_; "imports"; file] -> imports file
  | [_; "compilation"; file] -> compilation file
  | _ -> failwith "usage: stage2_probe (parse|typed|imports|compilation) path"
