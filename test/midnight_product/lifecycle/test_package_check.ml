open Support
let with_bundle ?(which="scalar") f=temp(fun dir->let output=Filename.concat dir "bundle" in
 let result=lifecycle_ok(build ~which dir output) in f dir output result)
let ()=
 List.iter(fun which->let abi=Yojson.Safe.from_string(fixture which "abi") and exec=Yojson.Safe.from_string(fixture which "exec") in
   ignore(template_ok(Direct_executor_template.validate ~abi ~exec));
   check(Result.is_error(Direct_executor_template.validate ~abi ~exec:(set "execIrVersion"(`Int 2)exec)))"wrong exec version accepted";
   check(Result.is_error(Direct_executor_template.validate ~abi:(set "abiSchemaVersion"(`Int 2)abi) ~exec))"wrong ABI version accepted") ["scalar";"board";"field"];
 with_bundle(fun _ root result->
   let checked=checker_ok(Direct_package_check.check ~root) in check(identity result.descriptor=identity checked)"package identity differs";
   write(Filename.concat root "README.md")"Unrelated documentation\n";
   check(identity(checker_ok(Direct_package_check.check ~root))=identity checked)"documentation changes identity");
 with_bundle(fun dir root _->
   let sentinel=Filename.concat dir "EXECUTED" in
   mutate_file root "contract/index.js" (fun s->s^"\nimport fs from 'node:fs'; fs.writeFileSync("^Yojson.Safe.to_string(`String sentinel)^",'bad');\n");
   assert_bad root "rehash arbitrary JS accepted";check(not(Sys.file_exists sentinel))"checker ran package JS");
 with_bundle(fun _ root _->Unix.unlink(Filename.concat root "contract/index.js");assert_bad root "missing JS accepted");
 with_bundle(fun _ root _->mutate_file root "contract/index.js"(fun _->"");assert_bad root "empty JS accepted");
 with_bundle(fun dir root _->let p=Filename.concat root "contract/index.js" in let outside=Filename.concat dir "outside" in
   write outside(read p);Unix.unlink p;Unix.symlink outside p;assert_bad root "symlink asset accepted");
 with_bundle(fun _ root _->rewrite_manifest root(fun m->set "version" (`Int 2)m);assert_bad root "manifest version accepted");
 with_bundle(fun _ root _->rewrite_manifest root(fun m->set "files" (`List[`Assoc["path",`String "../escape";"sha256",`String(hash "x");"size",`Int 1]])m);assert_bad root "escaping path accepted");
 with_bundle(fun _ root _->write(Filename.concat root "keys/stale.prover")"stale";assert_bad root "stale pure asset accepted");
 with_bundle ~which:"board"(fun _ root _->ignore(checker_ok(Direct_package_check.check ~root));
   mutate_file root "keys/post_message.verifier"(fun _->"midnight:verifier-key[v5]:wrong");assert_bad root "wrong key version accepted");
 with_bundle ~which:"board"(fun _ root _->mutate_file root "zkir/post_message.bzkir"(fun _->"midnight:ir-source[v2-generic]:\001wrong");assert_bad root "wrong binary IR minor accepted");
 with_bundle(fun _ root _->rewrite_manifest root(fun m->set "profile" (set "credentials"(`Assoc["token",`String "sentinel"])(get "profile" m))m);assert_bad root "private profile field accepted");
 with_bundle(fun dir root result->
   let physical=Filename.concat dir "relocated" in
   let rec copy src dst=Unix.mkdir dst 0o700;Array.iter(fun n->let a=Filename.concat src n and b=Filename.concat dst n in
     if(Unix.lstat a).Unix.st_kind=Unix.S_DIR then copy a b else write b(read a))(Sys.readdir src) in
   copy(Unix.realpath root)physical;
   check(identity(checker_ok(Direct_package_check.check ~root:physical))=identity result.descriptor)"relocation changed identity";
   let evidence=Filename.concat dir "evidence" in Unix.mkdir evidence 0o700;write(Filename.concat evidence "scenario.json")"{\"proofVerified\":true}";
   check(identity(checker_ok(Direct_package_check.check ~root:physical))=identity result.descriptor)"external evidence changed identity");
 print_endline "package checks: scalar/board, tamper and rehash, side-effect sentinel, missing/empty, symlink/escape, versions, stale keys, relocation, external evidence passed"

let ()=
 let abi=Yojson.Safe.from_string(fixture "scalar" "abi") and exec=Yojson.Safe.from_string(fixture "scalar" "exec") in
 let bad j label=check(Result.is_error(Direct_executor_template.validate ~abi ~exec:j))label in
 let map_circuits f=set "circuits" (`List(List.map f(list(get "circuits" exec))))exec in
 bad(map_circuits(fun c->set "body"(`List[])c))"missing scalar return accepted";
 bad(map_circuits(fun c->set "body"(`List[`Assoc["step",`String "return";"wire",`String "wire-9999"]])c))"unknown return wire accepted";
 bad(map_circuits(fun c->set "publicInputs"(`List[])c))"missing argument accepted";
 let bad_descriptors f=set "descriptors"(`List(List.map f(list(get "descriptors" exec))))exec in
 bad(bad_descriptors(fun d->set "kind"(`String "vector")d))"composite descriptor accepted";
 bad(bad_descriptors(fun d->set "bits"(`Int 7)d))"invalid integer width accepted";
 bad(bad_descriptors(fun d->set "max"(`Intlit "18446744073709551615")d))"unsafe numeric maximum accepted";
 bad(map_circuits(fun c->let wires=list(get "wires" c) in
   set "wires"(`List(wires@[List.hd wires]))c))"duplicate execution wire accepted";
 let board=Yojson.Safe.from_string(fixture "board" "exec") and board_abi=Yojson.Safe.from_string(fixture "board" "abi") in
 let board_circuits=list(get "circuits" board) in
 let first=List.hd board_circuits in let body=list(get "body" first) in
 let unbound=set "circuits"(`List(set "body"(`List(List.tl body))first::List.tl board_circuits))board in
 check(Result.is_error(Direct_executor_template.validate ~abi:board_abi ~exec:unbound))"declared but unbound wire accepted";
 print_endline "execution checker: scalar matrix, lossless integer metadata, argument sets, duplicate/unbound wires, and missing returns passed"

let ()=
 with_bundle ~which:"board"(fun _ root _->Unix.unlink(Filename.concat root "keys/clear_message.prover");assert_bad root "missing prover accepted");
 with_bundle(fun _ root _->
   let text=read(Filename.concat root "manifest.json") in
   write(Filename.concat root "manifest.json")("{\"version\":1,"^String.sub text 1(String.length text-1));assert_bad root "duplicate manifest key accepted");
 with_bundle(fun _ root _->
   mutate_file root "contract.midnight-abi.json"(fun text->Yojson.Safe.to_string(set "backendMode"(`String "compact-managed-zkir")(Yojson.Safe.from_string text)));
   assert_bad root "managed ABI accepted as direct bundle");
 print_endline "package negatives: missing prover, duplicate keys, managed-mode mismatch passed"

let ()=
 let abi=Yojson.Safe.from_string(fixture "scalar" "abi") and exec=Yojson.Safe.from_string(fixture "scalar" "exec") in
 let circuit=List.hd(list(get "circuits" exec)) in
 let bad c label=check(Result.is_error(Direct_executor_template.validate ~abi ~exec:(set "circuits"(`List[c])exec)))label in
 let wires=list(get "wires" circuit) in
 bad(set "wires"(`List(set "constant"(`Assoc["kind",`String "uint";"value",`String "1"])(List.hd wires)::List.tl wires))circuit)"public argument overwritten by constant";
 let body=List.map(fun s->if get "step" s=`String "return" then set "descriptor"(`String "missing")s else s)(list(get "body" circuit)) in
 bad(set "body"(`List body)circuit)"return descriptor override accepted";
 print_endline "execution negatives: input overwrite and return descriptor mismatch passed"

let ()=with_bundle(fun _ root _->
 mutate_file root "compiler/contract-info.json"(fun s->Yojson.Safe.to_string(set "proofBundleAvailable"(`Bool true)(Yojson.Safe.from_string s)));
 assert_bad root "false proof asset availability accepted";
 print_endline "package metadata: forged proof asset availability rejected")

let ()=
 let plain=fixture "scalar" "exec" in
 let parsed=Yojson.Safe.from_string plain in
 let canonical=Yojson.Safe.pretty_to_string ~std:true parsed^"\n" in
 let abi=Yojson.Safe.from_string(fixture "scalar" "abi") in
 let circuits=template_ok(Direct_executor_template.validate ~abi ~exec:parsed) in
 List.iter(fun text->
   check(Yojson.Safe.from_string text=parsed)"formatting fixture changed semantic data";
   let actual=Direct_executor_template.render ~contract_name:"SCALAR-PUBLIC-RETURN" ~exec_ir_text:text ~circuits in
   let expected=Cabol_midnight.Midnight_js_package.assemble_index_js
     ~contract_name:"SCALAR-PUBLIC-RETURN" ~exec_ir_json:canonical
     ~exec_ir_digest:(hash text) ~pure_circuits:["identity"] ~provable_circuits:[] in
   check(actual=expected)"renderer embedded raw JSON formatting/comments instead of parsed canonical JSON")
   [plain;Yojson.Safe.to_string ~std:true parsed;canonical;"/* formatting-only */\n"^plain^"\n/* trailing-formatting-only */\n"];
 print_endline "executor rendering: harmless comments and formatting cannot cross the JSON boundary"

let ()=with_bundle(fun _ root _->
 let exec_path="contract.midnight-exec.json" in
 let original=read(Filename.concat root exec_path) in
 let commented="/* formatting-only */\n"^original^"\n/* trailing-formatting-only */\n" in
 let parsed=Yojson.Safe.from_string commented in
 check(parsed=Yojson.Safe.from_string original)"comment fixture changed execution data";
 let abi=load(Filename.concat root "contract.midnight-abi.json") in
 let circuits=template_ok(Direct_executor_template.validate ~abi ~exec:parsed) in
 write(Filename.concat root exec_path)commented;rehash root exec_path;
 let bind_js js=
   write(Filename.concat root "contract/index.js")js;rehash root "contract/index.js";
   mutate_file root "compiler/contract-info.json"(fun text->
     Yojson.Safe.to_string(Yojson.Safe.from_string text
       |>set "execIrDigestSha256"(`String(hash commented))
       |>set "entrypointDigestSha256"(`String(hash js)))) in
 (* Harmless reproduction of the old raw-token path, with all hashes and
    metadata recomputed. No bundle code is imported or executed. *)
 bind_js(Cabol_midnight.Midnight_js_package.assemble_index_js
   ~contract_name:"SCALAR-PUBLIC-RETURN" ~exec_ir_json:commented
   ~exec_ir_digest:(hash commented) ~pure_circuits:["identity"] ~provable_circuits:[]);
 assert_bad root "rehashed raw JSON comments crossed the generated-code boundary";
 bind_js(Direct_executor_template.render ~contract_name:"SCALAR-PUBLIC-RETURN" ~exec_ir_text:commented ~circuits);
 ignore(checker_ok(Direct_package_check.check ~root));
 print_endline "offline check: rehashed raw comments rejected; canonical regeneration accepted")

let ()=
 let abi,valid,invalid=pure_unit_variants() in
 List.iter(fun(label,exec)->ignore(template_ok(Direct_executor_template.validate ~abi ~exec));
   temp(fun dir->let result=lifecycle_ok(publish_fixture dir "bundle" abi exec) in
     check(result.compile_succeeded && result.artifact_ready && not result.deployment_ready)(label^": invalid pure readiness");
     ignore(checker_ok(Direct_package_check.check ~root:(Filename.concat dir "bundle")))))valid;
 let ordinary=List.assoc "explicit unit return" valid in
 let circuits=template_ok(Direct_executor_template.validate ~abi ~exec:ordinary) in
 List.iter(fun(label,exec)->
   check(Result.is_error(Direct_executor_template.validate ~abi ~exec))(label^": direct validation accepted malformed IR");
   temp(fun dir->ignore(lifecycle_ok(publish_fixture dir "bundle" abi ordinary));
     let root=Filename.concat dir "bundle" in
     rebind_exec root ~circuits exec;
     assert_bad root(label^": offline checker accepted rehashed malformed IR")))invalid;
 print_endline "runtime/termination checker: valid unit terminals accepted; runtime mismatch and fallthrough rejected directly and after complete rehash"

let ()=
 let abi,base,valid,invalid=expression_parity_variants() in
 let circuits=template_ok(Direct_executor_template.validate ~abi ~exec:base) in
 List.iter(fun(label,exec)->
   ignore(template_ok(Direct_executor_template.validate ~abi ~exec));
   temp(fun dir->ignore(lifecycle_ok(publish_fixture dir "bundle" abi base));
     let root=Filename.concat dir "bundle" in rebind_exec root ~circuits exec;
     ignore(checker_ok(Direct_package_check.check ~root)));ignore label)valid;
 let accepted=ref [] in
 List.iter(fun(label,exec)->
   if Result.is_ok(Direct_executor_template.validate ~abi ~exec) then accepted:=(label^" direct")::!accepted;
   temp(fun dir->ignore(lifecycle_ok(publish_fixture dir "bundle" abi base));
     let root=Filename.concat dir "bundle" in rebind_exec root ~circuits exec;
     if Result.is_ok(Direct_package_check.check ~root) then accepted:=(label^" rehashed")::!accepted))invalid;
 check(!accepted=[])("expression parity checker accepted: "^String.concat ", "(List.rev !accepted));
 print_endline "expression parity: equal/widening pads and exact nullish operator matrix accepted; narrowing/malformed selectors rejected directly and after full rehash"
