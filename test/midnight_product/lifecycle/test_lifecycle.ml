open Support
let ()=
 List.iter(fun minor->
   let j=Yojson.Safe.from_string source in let text=Yojson.Safe.to_string(set "version"(`Assoc["major",`Int 2;"minor",`Int minor])j) in
   match Cabol_midnight.Zkir_binary_emit.serialize_json_text text with
   | Ok bytes when String.length bytes>0->()
   | _->failwith "supported serializer minor failed") [0;1];
 check(Result.is_error(Cabol_midnight.Zkir_binary_emit.serialize_json_text
   {|{"version":{"major":2,"minor":2},"num_inputs":0,"instructions":[],"do_communications_commitment":false}|}))"unsupported serializer accepted";
 temp(fun dir->let output=Filename.concat dir "bundle" in
   let first=lifecycle_ok(build ~which:"board" dir output) in
   check(first.compile_succeeded && first.artifact_ready && first.deployment_ready && first.proof_verified="not-requested")"readiness conflated with proof";
   check(List.length first.artifacts=6)"board artifact provenance missing";
   List.iter(fun mode->check(Result.is_error(build ~which:"board" ~mode dir output))(mode^" keygen accepted");
     check(identity(checker_ok(Direct_package_check.check ~root:output))=identity first.descriptor)"failed repeat replaced good output") ["failure";"missing";"empty"];
   let repeated=lifecycle_ok(build ~which:"board" dir output) in
   check(identity repeated.descriptor=identity first.descriptor)"deterministic repeat differs";
   let pure=lifecycle_ok(build dir output) in
   check(pure.artifacts=[] && Array.length(Sys.readdir(Filename.concat output "keys"))=0)"removed circuits retained keys";
   check(identity pure.descriptor<>identity first.descriptor)"changed contract did not change identity";
   let before=Unix.readlink output in
   check(Result.is_error(build ~ir:["unexpected",source] dir output))"extra IR source accepted";
   check(Unix.readlink output=before)"invalid sources changed publication");
 temp(fun dir->let output=Filename.concat dir "physical" in Unix.mkdir output 0o700;write(Filename.concat output "keep")"good";
   check(Result.is_error(build dir output))"existing physical directory overwritten";check(read(Filename.concat output "keep")="good")"physical destination changed");
 temp(fun dir->let output=Filename.concat dir "bundle" in
   ignore(lifecycle_ok(build dir output));
   let lock=Unix.openfile(Filename.concat dir ".bundle.cabol-lock")[Unix.O_RDWR]0 in
   Unix.lockf lock Unix.F_TLOCK 0;
   let pid=Unix.fork() in if pid=0 then(Unix.close lock;let result=build dir output in
     exit(match result with Error e when e.code="destination-locked"->0|_->1));
   let _,status=Unix.waitpid []pid in Unix.close lock;check(status=Unix.WEXITED 0)"concurrent destination lock failed");
 temp(fun dir->let output=Filename.concat dir "bundle" in let first=lifecycle_ok(build dir output) in
   let pid=Unix.fork() in if pid=0 then(let result=build ~which:"board" ~mode:"slow" dir output in
     exit(match result with Error _->0|_->1));
   let started=Filename.concat dir "zkir-slow.started" in
   let deadline=Unix.gettimeofday()+.10. in
   while not(Sys.file_exists started) && Unix.gettimeofday()<deadline do ignore(Unix.select[][][]0.02)done;
   Unix.kill pid Sys.sigterm;let _,status=Unix.waitpid []pid in
   check(status=Unix.WEXITED 0)"interruption did not produce typed failure";
   check(identity(checker_ok(Direct_package_check.check ~root:output))=identity first.descriptor)"interruption damaged last package";
   ignore(lifecycle_ok(build dir output)));
 (* Mixed package: append the scalar fixture's pure entry to the board. The
    shared d0 is Uint64 in both fixtures; wire names are circuit-local. *)
 temp(fun dir->
   let board=Yojson.Safe.from_string(fixture "board" "abi") and scalar=Yojson.Safe.from_string(fixture "scalar" "abi") in
   let append field a b=set field (`List(list(get field a)@list(get field b))) a in
   let decl=append "entries" (get "declarationAbi" board)(get "declarationAbi" scalar) in
   let decl=append "storage" decl(get "declarationAbi" scalar) in
   let interface=append "circuits" (get "contractInterface" board)(get "contractInterface" scalar) in
   let abi=board|>set "declarationAbi" decl|>set "contractInterface" interface in
   let exec=append "circuits" (Yojson.Safe.from_string(fixture "board" "exec"))(Yojson.Safe.from_string(fixture "scalar" "exec")) in
   let toolchain=tool dir "good" in
   let output_dir=Filename.concat dir "mixed" in
   let result=lifecycle_ok(Direct_lifecycle.publish_prepared ~abi_text:(Yojson.Safe.to_string abi) ~exec_ir_text:(Yojson.Safe.to_string exec)
     ~ir_sources:["post_message",source;"clear_message",source] ~toolchain ~source_digest:(hash "mixed") ~output_dir ()) in
   check(List.length result.artifacts=6)"mixed package produced fictitious pure assets";
   ignore(checker_ok(Direct_package_check.check ~root:output_dir)));
 print_endline "lifecycle: serializer minors, keygen failure/missing/empty, repeat/removal, physical destination, lock, interruption, pure and mixed publication passed"
