type digest = string
type edge = Field of string | Element of string * int
type node_path = edge list
type source_ref = { repo_path:string; git_mode:string; git_oid:string; sha256:digest; bytes:int }
type host_origin = Physical of source_ref | Virtual of { derivation:digest; payload_sha256:digest; context:digest }
type span = { start_byte:int; end_byte:int; ghost:bool }
type node_ref = { host:digest; path:node_path; constructor:string; span:span }
type namespace = Value | Module | Module_type | Type | Constructor | Record_label | Class | Class_type | Instance_variable | Method
type decl_origin = Source of { owner_node:node_ref; name_occurrences:node_ref list } | Imported_signature of { package:digest; signature_digest:digest; signature_path:node_path }
type declaration = { id:digest; namespace:namespace; name:string; origin:decl_origin; binding_group:digest; declared_type:node_ref option }
type pattern_occurrence = { id:digest; node:node_ref; name:string; namespace:namespace; role:string; logical_binding:digest }
type syntax_node = { node:node_ref; children:(edge * digest) list }
type resolution = Needs_value of { expression:node_ref; references:digest list } | Needs_context of { context_obligation:digest } | Analysis_blocker of { occurrence:node_ref; feature:string }
type argument = { position:int; label:string; expression:node_ref }
type application = { node:node_ref; callee:node_ref; arguments:argument list; environment:digest; callee_resolution:resolution }
type obligation = { id:digest; node:node_ref; kind:string; detail:string }
type host = { schema:string; source:source_ref; host_id:digest; nodes:syntax_node list; occurrences:pattern_occurrence list; declarations:declaration list; applications:application list; obligations:obligation list }

let edge_to_string = function Field s -> "field:"^s | Element (s,i) -> Printf.sprintf "element:%s:%d" s i
let path_to_string p = String.concat "/" (List.map edge_to_string p)
let namespace_to_string = function Value->"value"|Module->"module"|Module_type->"module_type"|Type->"type"|Constructor->"constructor"|Record_label->"record_label"|Class->"class"|Class_type->"class_type"|Instance_variable->"instance_variable"|Method->"method"
let namespace_of_string = function "value"->Value|"module"->Module|"module_type"->Module_type|"type"->Type|"constructor"->Constructor|"record_label"->Record_label|"class"->Class|"class_type"->Class_type|"instance_variable"->Instance_variable|"method"->Method|s->invalid_arg ("namespace:"^s)
let member k v = (k,v)
let edge_json = function Field s -> `Assoc [member "kind" (`String "field");member "name" (`String s)] | Element(s,i)->`Assoc [member "kind" (`String "element");member "name" (`String s);member "index" (`Int i)]
let path_json p = `List (List.map edge_json p)
let span_json s = `Assoc [member "start_byte" (`Int s.start_byte);member "end_byte" (`Int s.end_byte);member "ghost" (`Bool s.ghost)]
let node_json n = `Assoc [member "host" (`String n.host);member "path" (path_json n.path);member "constructor" (`String n.constructor);member "span" (span_json n.span)]
let source_json s = `Assoc [member "repo_path" (`String s.repo_path);member "git_mode" (`String s.git_mode);member "git_oid" (`String s.git_oid);member "sha256" (`String s.sha256);member "bytes" (`Int s.bytes)]
let node_id n = n.host ^ ":" ^ path_to_string n.path
let syntax_json (s:syntax_node) = `Assoc [member "node" (node_json s.node);member "children" (`List (List.map (fun (e,d)->`Assoc [member "edge" (edge_json e);member "child" (`String d)]) s.children))]
let decl_origin_json = function
  | Source x -> `Assoc [member "kind" (`String "source");member "owner_node" (node_json x.owner_node);member "name_occurrences" (`List (List.map node_json x.name_occurrences))]
  | Imported_signature x -> `Assoc [member "kind" (`String "imported_signature");member "package" (`String x.package);member "signature_digest" (`String x.signature_digest);member "signature_path" (path_json x.signature_path)]
let decl_json (d:declaration) = `Assoc [member "id" (`String d.id);member "namespace" (`String (namespace_to_string d.namespace));member "name" (`String d.name);member "origin" (decl_origin_json d.origin);member "binding_group" (`String d.binding_group);member "declared_type" (match d.declared_type with None->`Null|Some n->node_json n)]
let occurrence_json (o:pattern_occurrence) = `Assoc [member "id" (`String o.id);member "node" (node_json o.node);member "name" (`String o.name);member "namespace" (`String (namespace_to_string o.namespace));member "role" (`String o.role);member "logical_binding" (`String o.logical_binding)]
let resolution_json = function Needs_value x -> `Assoc [member "kind" (`String "needs_value");member "expression" (node_json x.expression);member "references" (`List(List.map (fun s->`String s) x.references))] | Needs_context x -> `Assoc [member "kind" (`String "needs_context");member "context_obligation" (`String x.context_obligation)] | Analysis_blocker x -> `Assoc [member "kind" (`String "analysis_blocker");member "occurrence" (node_json x.occurrence);member "feature" (`String x.feature)]
let application_json (a:application) = `Assoc [member "node" (node_json a.node);member "callee" (node_json a.callee);member "arguments" (`List(List.map (fun x->`Assoc [member "position" (`Int x.position);member "label" (`String x.label);member "expression" (node_json x.expression)]) a.arguments));member "environment" (`String a.environment);member "callee_resolution" (resolution_json a.callee_resolution)]
let obligation_json o = `Assoc [member "id" (`String o.id);member "node" (node_json o.node);member "kind" (`String o.kind);member "detail" (`String o.detail)]
let host_to_json h = `Assoc [member "schema" (`String h.schema);member "source" (source_json h.source);member "host_id" (`String h.host_id);member "nodes" (`List(List.map syntax_json h.nodes));member "pattern_occurrences" (`List(List.map occurrence_json h.occurrences));member "declarations" (`List(List.map decl_json h.declarations));member "applications" (`List(List.map application_json h.applications));member "obligations" (`List(List.map obligation_json h.obligations))]

let failf fmt = Printf.ksprintf (fun s -> Error s) fmt
let string_field name = function `Assoc xs -> (match List.assoc_opt name xs with Some (`String s)->Ok s|Some _->failf "%s must be string" name|None->failf "missing field %s" name) | _->failf "object expected"
let bool_field name = function `Assoc xs -> (match List.assoc_opt name xs with Some (`Bool b)->Ok b|Some _->failf "%s must be bool" name|None->failf "missing field %s" name) | _->failf "object expected"
let int_field name = function `Assoc xs -> (match List.assoc_opt name xs with Some (`Int i)->Ok i|Some _->failf "%s must be int" name|None->failf "missing field %s" name) | _->failf "object expected"
let obj = function `Assoc x->Ok x|_->failf "object expected"
let list = function `List x->Ok x|_->failf "list expected"
let ( let* ) = Result.bind
module Result_ext = struct
  let map_list f xs =
    let rec loop acc = function
      | [] -> Ok (List.rev acc)
      | x :: xs -> let* y = f x in loop (y :: acc) xs
    in loop [] xs
end
let strict allowed xs = let names=List.map fst xs in if List.length names<>List.length(List.sort_uniq String.compare names) then failf "duplicate object key" else match List.find_opt (fun (k,_)->not(List.mem k allowed)) xs with Some(k,_)->failf "unknown field %s" k|None->Ok ()
let edge_of_json j = let* xs=obj j in let* ()=strict ["kind";"name";"index"] xs in match List.assoc_opt "kind" xs,List.assoc_opt "name" xs,List.assoc_opt "index" xs with Some(`String "field"),Some(`String n),None->Ok(Field n)|Some(`String "element"),Some(`String n),Some(`Int i) when i>=0->Ok(Element(n,i))|_->failf "invalid edge"
let path_of_json j = let* xs=list j in let rec loop acc=function []->Ok(List.rev acc)|x::tl->let* e=edge_of_json x in loop(e::acc)tl in loop [] xs
let span_of_json j = let* xs=obj j in let* ()=strict ["start_byte";"end_byte";"ghost"] xs in let* a=int_field "start_byte" j in let* b=int_field "end_byte" j in let* g=bool_field "ghost" j in if a<0||b<a then failf "invalid span" else Ok{start_byte=a;end_byte=b;ghost=g}
let source_of_json j = let* xs=obj j in let* ()=strict ["repo_path";"git_mode";"git_oid";"sha256";"bytes"] xs in let* p=string_field "repo_path" j in let* m=string_field "git_mode" j in let* o=string_field "git_oid" j in let* h=string_field "sha256" j in let* b=int_field "bytes" j in if b<0 then failf "negative bytes" else Ok{repo_path=p;git_mode=m;git_oid=o;sha256=h;bytes=b}
let required name xs = match List.assoc_opt name xs with Some x -> Ok x | None -> failf "missing field %s" name
let digest_field name j =
  let* s = string_field name j in
  if String.length s = 64 && String.for_all (function '0'..'9'|'a'..'f'|'A'..'F' -> true | _ -> false) s
  then Ok s else failf "%s must be a SHA-256 digest" name
let digest_value name = function
  | `String s when String.length s = 64 && String.for_all (function '0'..'9'|'a'..'f'|'A'..'F' -> true | _ -> false) s -> Ok s
  | _ -> failf "%s must be a SHA-256 digest" name
let node_of_json j = let* xs=obj j in let* ()=strict ["host";"path";"constructor";"span"] xs in let* h=digest_field "host" j in let* p=path_of_json (Option.get(List.assoc_opt "path" xs)) in let* c=string_field "constructor" j in let* s=span_of_json(Option.get(List.assoc_opt "span" xs)) in Ok{host=h;path=p;constructor=c;span=s}
let syntax_of_json j =
  let* xs=obj j in let* ()=strict ["node";"children"] xs in
  let* node=node_of_json (Option.get (List.assoc_opt "node" xs)) in
  let* children=list (Option.get (List.assoc_opt "children" xs)) in
  let* children=Result_ext.map_list (fun c ->
    let* ys=obj c in let* ()=strict ["edge";"child"] ys in
    let* edge=edge_of_json (Option.get (List.assoc_opt "edge" ys)) in
    let* child=digest_field "child" c in Ok (edge,child)) children in
  Ok {node;children}
let occurrence_of_json j =
  let* xs=obj j in let* ()=strict ["id";"node";"name";"namespace";"role";"logical_binding"] xs in
  let* id=digest_field "id" j in let* node=node_of_json (Option.get(List.assoc_opt "node" xs)) in
  let* name=string_field "name" j in let* ns=string_field "namespace" j in
  let* role=string_field "role" j in let* binding=digest_field "logical_binding" j in
  try Ok {id;node;name;namespace=namespace_of_string ns;role;logical_binding=binding} with Invalid_argument e -> failf "%s" e
let decl_origin_of_json j =
  let* xs=obj j in
  let* kind=string_field "kind" j in
  match kind with
  | "source" ->
      let* ()=strict ["kind";"owner_node";"name_occurrences"] xs in
      let* owner=node_of_json (Option.get(List.assoc_opt "owner_node" xs)) in
      let* names=list (Option.get(List.assoc_opt "name_occurrences" xs)) in
      let* names=Result_ext.map_list node_of_json names in Ok (Source {owner_node=owner;name_occurrences=names})
  | "imported_signature" ->
      let* ()=strict ["kind";"package";"signature_digest";"signature_path"] xs in
      let* package=digest_field "package" j in let* signature_digest=digest_field "signature_digest" j in
      let* signature_path=path_of_json (Option.get(List.assoc_opt "signature_path" xs)) in
      Ok (Imported_signature {package;signature_digest;signature_path})
  | _ -> failf "invalid declaration origin"
let declaration_of_json j =
  let* xs=obj j in let* ()=strict ["id";"namespace";"name";"origin";"binding_group";"declared_type"] xs in
  let* id=digest_field "id" j in let* ns=string_field "namespace" j in
  let* name=string_field "name" j in let* origin=decl_origin_of_json (Option.get(List.assoc_opt "origin" xs)) in
  let* binding_group=digest_field "binding_group" j in
  let* declared_type=match Option.get(List.assoc_opt "declared_type" xs) with `Null -> Ok None | x -> let* n=node_of_json x in Ok (Some n) in
  try Ok {id;namespace=namespace_of_string ns;name;origin;binding_group;declared_type} with Invalid_argument e -> failf "%s" e
let resolution_of_json j =
  let* xs=obj j in let* kind=string_field "kind" j in
  match kind with
  | "needs_value" ->
      let* ()=strict ["kind";"expression";"references"] xs in let* expression=node_of_json(Option.get(List.assoc_opt "expression" xs)) in
      let* refs=list(Option.get(List.assoc_opt "references" xs)) in let* refs=Result_ext.map_list (digest_value "reference") refs in Ok(Needs_value {expression;references=refs})
  | "needs_context" -> let* ()=strict ["kind";"context_obligation"] xs in let* id=digest_field "context_obligation" j in Ok(Needs_context {context_obligation=id})
  | "analysis_blocker" -> let* ()=strict ["kind";"occurrence";"feature"] xs in let* occurrence=node_of_json(Option.get(List.assoc_opt "occurrence" xs)) in let* feature=string_field "feature" j in Ok(Analysis_blocker {occurrence;feature})
  | _ -> failf "invalid resolution"
let application_of_json j =
  let* xs=obj j in let* ()=strict ["node";"callee";"arguments";"environment";"callee_resolution"] xs in
  let* node=node_of_json(Option.get(List.assoc_opt "node" xs)) in let* callee=node_of_json(Option.get(List.assoc_opt "callee" xs)) in
  let* args=list(Option.get(List.assoc_opt "arguments" xs)) in
  let* arguments=Result_ext.map_list (fun arg -> let* ys=obj arg in let* ()=strict ["position";"label";"expression"] ys in let* position=int_field "position" arg in if position<0 then failf "negative argument position" else let* label=string_field "label" arg in let* expression=node_of_json(Option.get(List.assoc_opt "expression" ys)) in Ok {position;label;expression}) args in
  let* environment=digest_field "environment" j in let* callee_resolution=resolution_of_json(Option.get(List.assoc_opt "callee_resolution" xs)) in Ok {node;callee;arguments;environment;callee_resolution}
let obligation_of_json j = let* xs=obj j in let* ()=strict ["id";"node";"kind";"detail"] xs in let* id=digest_field "id" j in let* node=node_of_json(Option.get(List.assoc_opt "node" xs)) in let* kind=string_field "kind" j in let* detail=string_field "detail" j in Ok {id;node;kind;detail}
let host_of_json j =
  let* xs=obj j in let* ()=strict ["schema";"source";"host_id";"nodes";"pattern_occurrences";"declarations";"applications";"obligations"] xs in
  let* schema=string_field "schema" j in let* source=source_of_json(Option.get(List.assoc_opt "source" xs)) in let* host_id=digest_field "host_id" j in
  let* node_jsons=list (Option.get(List.assoc_opt "nodes" xs)) in
  let* occurrence_jsons=list (Option.get(List.assoc_opt "pattern_occurrences" xs)) in
  let* declaration_jsons=list (Option.get(List.assoc_opt "declarations" xs)) in
  let* application_jsons=list (Option.get(List.assoc_opt "applications" xs)) in
  let* obligation_jsons=list (Option.get(List.assoc_opt "obligations" xs)) in
  let* nodes=Result_ext.map_list syntax_of_json node_jsons in
  let* occurrences=Result_ext.map_list occurrence_of_json occurrence_jsons in
  let* declarations=Result_ext.map_list declaration_of_json declaration_jsons in
  let* applications=Result_ext.map_list application_of_json application_jsons in
  let* obligations=Result_ext.map_list obligation_of_json obligation_jsons in
  Ok {schema;source;host_id;nodes;occurrences;declarations;applications;obligations}
let read_host path = try host_of_json (Yojson.Safe.from_file path) with Yojson.Json_error s->Error s|Sys_error s->Error s
let write_host path h = let oc=open_out_bin path in output_string oc (Yojson.Safe.pretty_to_string ~std:true(host_to_json h));output_char oc '\n';close_out oc
