let check yes message=if not yes then failwith message
let read p=let c=open_in_bin p in Fun.protect ~finally:(fun()->close_in_noerr c)(fun()->really_input_string c(in_channel_length c))
let write p s=let c=open_out_bin p in Fun.protect ~finally:(fun()->close_out_noerr c)(fun()->output_string c s)
let rec remove p=try if(Unix.lstat p).Unix.st_kind=Unix.S_DIR then(Array.iter(fun n->remove(Filename.concat p n))(Sys.readdir p);Unix.rmdir p)else Unix.unlink p with Unix.Unix_error(Unix.ENOENT,_,_)->()
let temp f=let p=Filename.temp_file "cabol-product-tests-" "" in Unix.unlink p;Unix.mkdir p 0o700;Fun.protect ~finally:(fun()->remove p)(fun()->f p)
let obj=function `Assoc xs->xs|_->failwith "object"
let get k j=List.assoc k(obj j)
let str=function `String s->s|_->failwith "string"
let set k v j=`Assoc((k,v)::List.remove_assoc k(obj j))
let list=function `List xs->xs|_->failwith "list"
let hash=Cabol_common.Sha256.hex_string
let load f=Yojson.Safe.from_string(read f)
let ok=function Ok x->x|Error _->failwith "expected success"
let lifecycle_ok=function Ok x->x|Error(e:Direct_lifecycle.error)->failwith(e.code^": "^e.detail)
let checker_ok=function Ok x->x|Error(e:Direct_package_check.error)->failwith(e.code^": "^e.detail)
let template_ok=function Ok x->x|Error(e:Direct_executor_template.error)->failwith(e.code^": "^e.detail)
let fixture which ext=
 let text=read("fixtures/"^which^"."^ext^".json") in
 if ext="abi" then Yojson.Safe.to_string(set "backendMode" (`String "direct-zkir") (Yojson.Safe.from_string text))^"\n" else text
let source={|{"version":{"major":2,"minor":0},"num_inputs":0,"instructions":[],"do_communications_commitment":false}|}
let tool root mode=
 let p=Filename.concat root("zkir-"^mode) in
 let action=match mode with
 | "good"->"printf 'midnight:prover-key[v7](ir-source[v2]):fake-test-payload' > \"$3\"\nprintf 'midnight:verifier-key[v6]:fake-test-payload' > \"$4\"\n"
 | "missing"->"exit 0\n"
 | "empty"->": > \"$3\"\n: > \"$4\"\n"
 | "failure"->"exit 7\n"
 | "slow"->"touch \"$0.started\"\nsleep 30\n"
 | _->failwith "mode" in
 write p("#!/bin/sh\nif [ \"$1\" = --version ]; then printf 'midnight-zkir 2.1.0\\n'; exit 0; fi\n"^action);Unix.chmod p 0o700;
 let profile=load "../fixtures/protocol-v1.json"|>get "profile" in
 let zkir=get "zkir" profile|>set "path"(`String p)|>set "sha256"(`String(hash(read p))) in
 Direct_toolchain.resolve(ok(Direct_toolchain.profile_of_json(set "zkir" zkir profile)))|>ok
let build ?(which="scalar") ?ir ?(mode="good") root output =
 let toolchain=tool root mode in
 let abi_text=fixture which "abi" and exec_ir_text=fixture which "exec" in
 let ir_sources=match ir with Some x->x|None->if which="board" then ["post_message",source;"clear_message",source] else [] in
 Direct_lifecycle.publish_prepared ~abi_text ~exec_ir_text ~ir_sources ~toolchain ~source_digest:(hash "source") ~output_dir:output ()
let identity descriptor=get "packageDigest" descriptor
let rewrite_manifest root f=
 let path=Filename.concat root "manifest.json" in
 let j=load path in let changed=f j in
 (* Preserve the generator's top-level field ordering. *)
 let changed=`Assoc(List.map(fun(k,v)->k,Option.value(List.assoc_opt k(obj changed))~default:v)(obj j)) in
 write path(Yojson.Safe.to_string changed^"\n")
let rehash root relative=
 rewrite_manifest root(fun m->set "files" (`List(List.map(fun r->if get "path" r=`String relative then
   `Assoc["path",`String relative;"sha256",`String(hash(read(Filename.concat root relative)));"size",`Int(String.length(read(Filename.concat root relative)))]else r)(list(get "files" m))))m)
let mutate_file root relative f=
 let p=Filename.concat root relative in write p(f(read p));rehash root relative
let assert_bad root label=check(Result.is_error(Direct_package_check.check ~root))label

let unit_fixture ()=
 let source={|IDENTIFICATION DIVISION.
CONTRACT-ID. UNIT-CHECK.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
    COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
PROCEDURE DIVISION.
ENTRY-POINT DONE.
    EXIT-CIRCUIT.
END CONTRACT UNIT-CHECK.
|} in
 let program=Cabol_parser.Parse.parse_string_exn source in
 let ir=Cabol_midnight.Midnight_ir.lower_program program in
 let abi=Cabol_midnight.Backend.midnight_abi_json ~backend_mode:Cabol_midnight.Backend.Official_direct_zkir ir in
 abi,Cabol_midnight.Exec_ir_emit.to_yojson ir
let pure_unit_variants ()=
 let abi,exec=unit_fixture() in
 let return=`Assoc["step",`String "return";"wire",`Null] in
 let fail=`Assoc["step",`String "fail";"code",`String "EXPECTED";"reason",`String "test rejection"] in
 let circuit=List.hd(list(get "circuits" exec)) in
 let body steps=set "circuits"(`List[set "body"(`List steps)circuit])exec in
 let branching yes no=
   let descriptor=`Assoc["id",`String "condition-type";"kind",`String "boolean";"compactType",`String "Boolean"] in
   let wire=`Assoc["id",`String "condition-wire";"type",`String "Boolean";"descriptor",`String "condition-type";
     "role",`String "constant";"storage",`Null;"constant",`Assoc["kind",`String "boolean";"value",`Bool true]] in
   let branch=`Assoc["step",`String "if";"conditionWire",`String "condition-wire";"then",`List yes;"else",`List no] in
   exec|>set "descriptors"(`List(descriptor::list(get "descriptors" exec)))
     |>set "circuits"(`List[circuit|>set "wires"(`List(wire::list(get "wires" circuit)))|>set "body"(`List[branch])]) in
 let runtime=get "costModel" exec in
 let runtime_variants=[
   "missing cost model",`Assoc(List.remove_assoc "costModel"(obj exec));
   "missing runtime",set "costModel"(`Assoc(List.remove_assoc "runtime"(obj runtime)))exec;
   "wrong runtime version",set "costModel"(set "runtime"(`String "@midnight-ntwrk/compact-runtime@0.15.0")runtime)exec;
   "wrong runtime package",set "costModel"(set "runtime"(`String "other-runtime@0.16.0")runtime)exec] in
 abi,["explicit unit return",exec;"explicit failure",body[fail];"both branches terminate",branching[return][fail]],
 runtime_variants@["empty unit body",body[];"unit branch falls through",branching[return][]]
let publish_fixture dir name abi exec=
 Direct_lifecycle.publish_prepared ~abi_text:(Yojson.Safe.to_string abi)
   ~exec_ir_text:(Yojson.Safe.to_string exec) ~ir_sources:[] ~toolchain:(tool dir "good")
   ~source_digest:(hash "pure-unit") ~output_dir:(Filename.concat dir name)()
let rebind_exec root ~circuits exec=
 let exec_ir_text=Direct_executor_template.canonical_exec_ir_text(Yojson.Safe.to_string exec) in
 let js=Direct_executor_template.render ~contract_name:(str(get "contract" exec)) ~exec_ir_text ~circuits in
 write(Filename.concat root "contract.midnight-exec.json")exec_ir_text;rehash root "contract.midnight-exec.json";
 write(Filename.concat root "contract/index.js")js;rehash root "contract/index.js";
 mutate_file root "compiler/contract-info.json"(fun text->Yojson.Safe.to_string(Yojson.Safe.from_string text
   |>set "execIrDigestSha256"(`String(hash exec_ir_text))|>set "entrypointDigestSha256"(`String(hash js))))

let expression_parity_variants ()=
 let abi,base=unit_fixture() in
 let circuit=List.hd(list(get "circuits" base)) in
 let wire id typ descriptor constant=`Assoc["id",`String id;"type",`String typ;"descriptor",`String descriptor;
   "constant",constant;"role",`String "constant";"storage",`Null] in
 let unit_body descriptors wires expr=
   base|>set "descriptors"(`List descriptors)|>set "circuits"(`List[circuit
     |>set "wires"(`List wires)|>set "body"(`List[
       `Assoc["step",`String "eval";"into",`String "output";"expr",expr];
       `Assoc["step",`String "return";"wire",`Null]])]) in
 let bytes_descriptor id n=`Assoc["id",`String id;"kind",`String "bytes";"compactType",`String(Printf.sprintf "Bytes<%d>" n);"length",`Int n] in
 let pad size width=
   let typ n=Printf.sprintf "Bytes<%d>" n in
   unit_body [bytes_descriptor "input-type" size;bytes_descriptor "output-type" width]
     [wire "input"(typ size)"input-type"(`Assoc["kind",`String "bytes";"hex",`String(String.make(size*2)'0')]);
      wire "output"(typ width)"output-type" `Null]
     (`Assoc["kind",`String "pad-bytes";"width",`Int width;"value",`Assoc["wire",`String "input"]]) in
 let bool_descriptor id=`Assoc["id",`String id;"kind",`String "boolean";"compactType",`String "Boolean"] in
 let uint_descriptor id=`Assoc["id",`String id;"kind",`String "uint";"compactType",`String "Uint<64>";"bits",`Int 64;"max",`String "18446744073709551615"] in
 let binary semantic selector fallback=
   let boolean=semantic="and" and output_uint=semantic="add" in
   let typ=if boolean then "Boolean" else "Uint<64>" in
   let constant=if boolean then `Assoc["kind",`String "boolean";"value",`Bool true] else `Assoc["kind",`String "uint";"value",`String "1"] in
   let fields=["kind",`String "binary-op";"operator",fallback;"left",`Assoc["wire",`String "input"];"right",`Assoc["wire",`String "input"]] in
   let fields=match selector with None->fields|Some j->("operatorKind",j)::fields in
   unit_body [(if boolean then bool_descriptor else uint_descriptor)"input-type";
     (if output_uint then uint_descriptor else bool_descriptor)"output-type"]
     [wire "input" typ "input-type" constant;wire "output"(if output_uint then "Uint<64>" else "Boolean")"output-type" `Null] (`Assoc fields) in
 let matrix=["equal","==";"not-equal","!=";"greater-than",">";"and","&&";"add","+"] in
 let supported=List.concat_map(fun(kind,symbol)->[
   "named "^kind,binary kind (Some(`String kind))(`String symbol);
   "symbol "^symbol,binary kind (Some(`String symbol))(`String "unused-fallback")])matrix in
 let valid=["pad equal width",pad 2 2;"pad widening",pad 2 4;"pad empty",pad 0 0;
   "operator kind absent",binary "add" None (`String "+");
   "operator kind null",binary "add" (Some `Null)(`String "+");
   "named operator ignores unused fallback",binary "add"(Some(`String "add"))(`Bool false)]@supported in
 let invalid=["pad narrowing",pad 2 1]@
   List.map(fun(label,kind)->label,binary "add"(Some kind)(`String "+"))[
     "boolean operator kind",`Bool true;"numeric operator kind",`Int 1;
     "array operator kind",`List[];"object operator kind",`Assoc[];
     "unknown string operator kind",`String "unknown"] in
 abi,base,valid,invalid
