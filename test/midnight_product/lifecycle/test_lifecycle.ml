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
   check(not pure.deployment_ready && pure.compile_succeeded && pure.artifact_ready)"pure-only package claimed deployment readiness";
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
   check(result.deployment_ready)"mixed package with provable circuits lost deployment readiness";
   ignore(checker_ok(Direct_package_check.check ~root:output_dir)));
 print_endline "lifecycle: serializer minors, keygen failure/missing/empty, repeat/removal, physical destination, lock, interruption, pure and mixed publication passed"

(* Opt-in local installed-tool smoke. The default gate never generates real
   keys or contacts chain services. Supply the installed public profile only. *)
let ()=if Array.length Sys.argv=3 && Sys.argv.(1)="--native-profile" then (
 let profile=ok(Direct_toolchain.profile_of_json(load Sys.argv.(2))) in
 let toolchain=ok(Direct_toolchain.resolve profile) in
 List.iter(fun source_path->temp(fun dir->
   let source_text=read source_path in
   let program=match Cabol_parser.Parse.parse_and_validate_file source_path with Ok p->p|Error _->failwith "native fixture must parse" in
   let ir=Cabol_midnight.Midnight_ir.lower_program program in
   let abi_text=Yojson.Safe.pretty_to_string(Cabol_midnight.Backend.midnight_abi_json ~backend_mode:Cabol_midnight.Backend.Official_direct_zkir ir)^"\n" in
   let output_dir=Filename.concat dir "bundle" in
   let start=Unix.gettimeofday() in
   let result=lifecycle_ok(Direct_lifecycle.compile ~on_diagnostic:prerr_endline ~ir ~abi_text ~toolchain ~source_digest:(hash source_text) ~output_dir ()) in
   ignore(checker_ok(Direct_package_check.check ~root:output_dir));
   Printf.printf "native compile/check %s: %d assets, proof=%s, package=%s, seconds=%.2f\n%!" source_path (List.length result.artifacts)result.proof_verified(str(identity result.descriptor))(Unix.gettimeofday()-.start)))
   ["fixtures/board.cabol";"fixtures/scalar-ledger.cabol"])

let ()=temp(fun dir->
 let abi=Yojson.Safe.from_string(fixture "scalar" "abi") and exec=Yojson.Safe.from_string(fixture "scalar" "exec") in
 let callback=`Assoc["sourceName",`String "LOCAL";"compactName",`String "local";"arguments",`List[];"returnType",`String "Uint<64>"] in
 let decl=set "witnessCallbacks"(`List[callback])(get "declarationAbi" abi) in
 let interface=get "contractInterface" abi in
 let boundaries=List.map(fun c->c|>set "proofSurface"(`String "impure-witness-runtime")|>set "witnessCallbacks"(`List[callback]))(list(get "circuits" interface)) in
 let abi=abi|>set "declarationAbi" decl|>set "contractInterface"(set "circuits"(`List boundaries)interface) in
 let circuits=List.map(fun c->let body=list(get "body" c) in
   let into=get "into"(List.hd body) in
   let step=`Assoc["step",`String "witness";"compactTarget",`String "local";"returnType",`String "Uint<64>";"returnDescriptor",`String "d0";"args",`List[];"into",into] in
   set "body"(`List(step::List.tl body))c)(list(get "circuits" exec)) in
 let exec=set "circuits"(`List circuits)exec in
 let toolchain=tool dir "good" in
 let result=lifecycle_ok(Direct_lifecycle.publish_prepared ~abi_text:(Yojson.Safe.to_string abi) ~exec_ir_text:(Yojson.Safe.to_string exec)
   ~ir_sources:[] ~toolchain ~source_digest:(hash "witness") ~output_dir:(Filename.concat dir "witness")()) in
 check(result.artifacts=[])"witness-only package fabricated proving assets";
 check(not result.deployment_ready)"witness-only package claimed deployment readiness";
 let circuit=List.hd(list(get "circuits" result.descriptor)) in
 check(get "class" circuit=`String "witness-runtime")"witness classification lost";
 print_endline "witness-only package: local execution class without proving assets passed")

let ()=temp(fun dir->
 let physical=Filename.concat dir "foreign" and output=Filename.concat dir "bundle" in
 Unix.mkdir physical 0o700;write(Filename.concat physical "sentinel")"keep";Unix.symlink "foreign" output;
 check(Result.is_error(build dir output))"foreign output symlink replaced";
 check(Unix.readlink output="foreign" && read(Filename.concat physical "sentinel")="keep")"foreign output mutated";
 check(Result.is_error(build ~which:"board" ~ir:["post_message","{}";"clear_message",source] dir(Filename.concat dir "invalid")))"malformed serializer source escaped typed error";
 print_endline "publication negatives: foreign symlink preservation and malformed source passed")

let ()=temp(fun dir->
 let output=Filename.concat dir "new/nested/bundle" in
 ignore(lifecycle_ok(build dir output));ignore(checker_ok(Direct_package_check.check ~root:output));
 print_endline "publication: missing destination parents created and checked")

let ()=temp(fun dir->
 let abi_text=fixture "scalar" "abi" and plain=fixture "scalar" "exec" in
 let canonical=Yojson.Safe.pretty_to_string ~std:true (Yojson.Safe.from_string plain)^"\n" in
 let toolchain=tool dir "good" in
 let publish name exec_ir_text=
   let output_dir=Filename.concat dir name in
   let result=lifecycle_ok(Direct_lifecycle.publish_prepared ~abi_text ~exec_ir_text ~ir_sources:[] ~toolchain
     ~source_digest:(hash "canonical-input") ~output_dir ()) in
   check(read(Filename.concat output_dir "contract.midnight-exec.json")=canonical)"publication retained noncanonical execution text";
   ignore(checker_ok(Direct_package_check.check ~root:output_dir));result in
 let standard=publish "standard" plain in
 let commented=publish "commented" ("/* formatting-only */\n"^plain^"\n/* trailing-formatting-only */\n") in
 check(identity standard.descriptor=identity commented.descriptor)"formatting-only input changed canonical package identity";
 print_endline "publication: parsed execution IR has stable canonical bytes and identity")

let ()=
 let abi,valid,invalid=pure_unit_variants() in
 temp(fun dir->
   List.iteri(fun i(_,exec)->ignore(lifecycle_ok(publish_fixture dir("valid-"^string_of_int i)abi exec));
     ignore(checker_ok(Direct_package_check.check ~root:(Filename.concat dir("valid-"^string_of_int i)))))valid;
   List.iteri(fun i(label,exec)->
     let name="invalid-"^string_of_int i in
     check(Result.is_error(publish_fixture dir name abi exec))(label^": publication accepted malformed IR");
     check(not(Sys.file_exists(Filename.concat dir name)))(label^": malformed publication became visible"))invalid);
 print_endline "runtime/termination publication: valid unit bodies accepted; invalid runtime and fallthrough refused before publication"

exception Test_deadline
let ()=temp(fun dir->
 let old=Filename.concat dir "old" and fresh=Filename.concat dir "fresh" in
 let destination=Filename.concat dir "bundle" and link=Filename.concat dir "publish" in
 Unix.mkdir old 0o700;write(Filename.concat old "marker")"old";
 Unix.mkdir fresh 0o700;write(Filename.concat fresh "marker")"new";
 Unix.symlink "old" destination;Unix.symlink "fresh" link;
 let published=ref false and delivered=ref false in
 let previous_mask=Unix.sigprocmask Unix.SIG_UNBLOCK [Sys.sigalrm] in
 let before=Unix.sigprocmask Unix.SIG_BLOCK [] in
 let handler=Sys.signal Sys.sigalrm(Sys.Signal_handle(fun _->delivered:=true;raise Test_deadline)) in
 Fun.protect ~finally:(fun()->ignore(Sys.signal Sys.sigalrm handler);ignore(Unix.sigprocmask Unix.SIG_SETMASK previous_mask)) (fun()->
   (try
     Fun.protect ~finally:(fun()->if not !published then remove fresh)(fun()->
       Direct_lifecycle.with_publication_signals_blocked(fun()->
         Unix.rename link destination;
         (* Deterministic deadline at the rename/commit boundary. No timers,
            other processes, or timing assumptions are needed. *)
         Unix.kill(Unix.getpid())Sys.sigalrm;
         Gc.minor();
         check(not !delivered)"deadline delivered inside publication critical section";
         published:=true));
     failwith "pending deadline was not delivered when mask restored"
    with Test_deadline->());
   check !delivered "deadline signal was lost";
   check !published "deadline interrupted publication before its commit flag";
   check(read(Filename.concat destination "marker")="new")"deadline cleanup removed the published generation";
   check(read(Filename.concat old "marker")="old")"deadline removed old generation";
   check(Unix.sigprocmask Unix.SIG_BLOCK []=before)"deadline changed caller signal mask");
 print_endline "publication: deadline signal deferred until rename and commit; complete generation preserved")

let ()=temp(fun dir->
 let old=Filename.concat dir "old" and fresh=Filename.concat dir "fresh" in
 let destination=Filename.concat dir "bundle" and link=Filename.concat dir "publish" in
 Unix.mkdir old 0o700;write(Filename.concat old "marker")"old";Unix.mkdir fresh 0o700;
 Unix.symlink "old" destination;Unix.symlink "fresh" link;
 let before=Unix.sigprocmask Unix.SIG_BLOCK [] in
 (try Fun.protect ~finally:(fun()->remove fresh)(fun()->
   Direct_lifecycle.with_publication_signals_blocked(fun()->raise Test_deadline)) with Test_deadline->());
 check(read(Filename.concat destination "marker")="old")"pre-publication exception changed old package";
 check(not(Sys.file_exists fresh))"pre-publication exception retained failed stage";
 check(Unix.sigprocmask Unix.SIG_BLOCK []=before)"exception changed caller signal mask";
 print_endline "publication: pre-rename exception preserves old generation and cleans failed stage")

(* 0.9.2 R2 SIGALRM post-commit: a deadline delivered only when the mask is
   restored AFTER the atomic rename committed must not surface as a failure.
   The call succeeds with its value and reports through on_diagnostic
   (success-with-diagnostic), the published generation stays intact, and the
   caller's mask is restored. This is the Product_service.compile contract:
   its on_diagnostic is forwarded here, so a post-commit deadline reaches
   product callers as success plus the diagnostic, never compile-timeout. *)
let ()=temp(fun dir->
 let old=Filename.concat dir "old" and fresh=Filename.concat dir "fresh" in
 let destination=Filename.concat dir "bundle" and link=Filename.concat dir "publish" in
 Unix.mkdir old 0o700;write(Filename.concat old "marker")"old";
 Unix.mkdir fresh 0o700;write(Filename.concat fresh "marker")"new";
 Unix.symlink "old" destination;Unix.symlink "fresh" link;
 let published=ref false and delivered=ref false and diagnostics=ref [] in
 let previous_mask=Unix.sigprocmask Unix.SIG_UNBLOCK [Sys.sigalrm] in
 let before=Unix.sigprocmask Unix.SIG_BLOCK [] in
 let handler=Sys.signal Sys.sigalrm(Sys.Signal_handle(fun _->delivered:=true;raise Test_deadline)) in
 Fun.protect ~finally:(fun()->ignore(Sys.signal Sys.sigalrm handler);ignore(Unix.sigprocmask Unix.SIG_SETMASK previous_mask)) (fun()->
   let value=
     Direct_lifecycle.with_publication_signals_blocked
       ~on_diagnostic:(fun text->diagnostics:=text::!diagnostics)
       ~is_committed:(fun () -> !published)
       (fun()->
         Unix.rename link destination;
         Unix.kill(Unix.getpid())Sys.sigalrm;
         Gc.minor();
         check(not !delivered)"post-commit: deadline delivered inside publication critical section";
         published:=true;
         "committed-value") in
   check(value="committed-value")"post-commit deadline did not propagate the committed value";
   check !delivered "post-commit: deadline signal was lost";
   check !published "post-commit: deadline removed the published generation";
   check(read(Filename.concat destination "marker")="new")"post-commit deadline changed the published generation";
   check(List.exists(fun text->String.length text>=17 && String.sub text 0 17="compile deadline ")(List.rev !diagnostics))
     "post-commit deadline was not reported as a success diagnostic";
   check(Unix.sigprocmask Unix.SIG_BLOCK []=before)"post-commit deadline changed caller signal mask");
 print_endline "publication: post-commit deadline succeeds with diagnostic; committed generation preserved")

let ()=
 let abi,_,valid,invalid=expression_parity_variants() in
 temp(fun dir->
   List.iteri(fun i(_,exec)->ignore(lifecycle_ok(publish_fixture dir("valid-expression-"^string_of_int i)abi exec)))valid;
   let accepted=ref [] in
   List.iteri(fun i(label,exec)->let name="invalid-expression-"^string_of_int i in
     if Result.is_ok(publish_fixture dir name abi exec) || Sys.file_exists(Filename.concat dir name) then
       accepted:=label::!accepted)invalid;
   check(!accepted=[])("expression parity publication accepted: "^String.concat ", "(List.rev !accepted)));
 print_endline "expression parity publication: supported pad/operator cases ready; narrowing and malformed selectors refused before visibility"
