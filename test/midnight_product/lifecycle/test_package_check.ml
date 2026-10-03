open Support
let with_bundle ?(which="scalar") f=temp(fun dir->let output=Filename.concat dir "bundle" in
 let result=lifecycle_ok(build ~which dir output) in f dir output result)
let ()=
 List.iter(fun which->let abi=Yojson.Safe.from_string(fixture which "abi") and exec=Yojson.Safe.from_string(fixture which "exec") in
   ignore(template_ok(Direct_executor_template.validate ~abi ~exec));
   check(Result.is_error(Direct_executor_template.validate ~abi ~exec:(set "execIrVersion"(`Int 2)exec)))"wrong exec version accepted";
   check(Result.is_error(Direct_executor_template.validate ~abi:(set "abiSchemaVersion"(`Int 2)abi) ~exec))"wrong ABI version accepted") ["scalar";"board"];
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
