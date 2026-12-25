type error = { code : string; detail : string }
type artifact = { circuit : string; path : string; sha256 : string; size : int;
                  producer : string; tool_sha256 : string option }
type compilation = { descriptor : Yojson.Safe.t; compile_succeeded : bool;
  artifact_ready : bool; deployment_ready : bool; proof_verified : string;
  artifacts : artifact list }
exception Failed of error
let fail code detail=raise(Failed {code;detail})
let guard f=try Ok(f()) with
 | Failed e->Error e
 | Unix.Unix_error _|Sys_error _->Error{code="lifecycle-io";detail="Cannot publish the output bundle"}
 | Yojson.Json_error _|Yojson.Safe.Util.Type_error _|Invalid_argument _|Failure _|End_of_file->Error{code="lifecycle-input";detail="Invalid lowered artifact"}
let tool_result=function Ok x->x|Error(e:Direct_toolchain.error)->fail e.code e.detail
let checked_result=function Ok x->x|Error(e:Direct_package_check.error)->fail e.code e.detail
let policy_result ~abi ~exec =
  match Midnight_map_policy.validate_for_product ~abi ~exec with
  | Ok (circuits, _) -> circuits
  | Error (e : Direct_executor_template.error) -> fail e.code e.detail
let hash=Cabol_common.Sha256.hex_string
let exists p=try ignore(Unix.lstat p);true with Unix.Unix_error(Unix.ENOENT,_,_)->false
let rec remove_owned p=
 if exists p then if (Unix.lstat p).Unix.st_kind=Unix.S_DIR then
   (Array.iter(fun n->remove_owned(Filename.concat p n))(Sys.readdir p);Unix.rmdir p)
 else Unix.unlink p
let write p contents=
 let c=open_out_bin p in Fun.protect ~finally:(fun()->close_out_noerr c)(fun()->
 output_string c contents;flush c;Unix.fsync(Unix.descr_of_out_channel c))
let sync_dir p=
 let fd=Unix.openfile p [Unix.O_RDONLY] 0 in
 Fun.protect ~finally:(fun()->Unix.close fd)(fun()->
 try Unix.fsync fd with Unix.Unix_error((Unix.EINVAL|Unix.EBADF),_,_)->())
let rec sync_tree p=
 Array.iter(fun n->let f=Filename.concat p n in
   match (Unix.lstat f).Unix.st_kind with
   | Unix.S_DIR->sync_tree f
   | Unix.S_REG->let fd=Unix.openfile f [Unix.O_RDONLY] 0 in Fun.protect ~finally:(fun()->Unix.close fd)(fun()->Unix.fsync fd)
   | _->fail "lifecycle-unsafe" "Generated package contains a nonregular asset") (Sys.readdir p);
 sync_dir p
let rec ensure_parent path=
 if not(exists path) then (
   let parent=Filename.dirname path in
   if parent<>path then ensure_parent parent;
   try Unix.mkdir path 0o755 with Unix.Unix_error(Unix.EEXIST,_,_)->())
let with_publication_signals_blocked ?(on_diagnostic=fun _->()) ?is_committed action=
 let previous=Unix.sigprocmask Unix.SIG_BLOCK [Sys.sigint;Sys.sigterm;Sys.sigalrm] in
 (* Restoring the mask can deliver the caller's raising deadline handler. Keep
    that exception intact; Fun.protect would wrap it in Finally_raised.
    Post-commit exception (Owner Ruling, SIGALRM): if the publication already
    committed before the mask restore delivers a pending deadline, the bundle
    is published and must be reported as success-with-diagnostic, never as a
    failure after commit. Pre-commit exceptions keep their identity. *)
 let committed () = match is_committed with Some f -> f () | None -> false in
 match action() with
 | value->
   (try ignore(Unix.sigprocmask Unix.SIG_SETMASK previous)
    with _ when committed() ->
      on_diagnostic "compile deadline fired after atomic publication; bundle already committed, reporting success with diagnostic";
      (* The delivered deadline already fired; re-asserting the caller's
         mask cannot re-deliver it and leaves the mask restored. *)
      (try ignore(Unix.sigprocmask Unix.SIG_SETMASK previous) with _ -> ()));
   value
 | exception error->
   let trace=Printexc.get_raw_backtrace() in
   (try ignore(Unix.sigprocmask Unix.SIG_SETMASK previous)
    with _ when committed() ->
      on_diagnostic "compile deadline fired after atomic publication; bundle already committed, reporting success with diagnostic");
   (* An exception raised by the action itself keeps its identity even
      post-commit (no result value exists to succeed with); the publication
      action runs nothing after setting its commit flag, so the reachable
      post-commit deadline delivery is the mask restore in the value branch
      above, which succeeds with a diagnostic. *)
   if committed() then
     on_diagnostic "exception after atomic publication; bundle already committed";
   Printexc.raise_with_backtrace error trace
let publish_prepared ?(on_diagnostic=fun _->()) ~abi_text ~exec_ir_text ~ir_sources
    ~(toolchain:Direct_toolchain.resolved) ~source_digest ~output_dir ()=guard(fun()->
 if String.length source_digest<>64 || not(String.for_all(function '0'..'9'|'a'..'f'->true|_->false)source_digest) then
   fail "lifecycle-input" "Source digest must be a lowercase SHA256";
 let abi=Yojson.Safe.from_string abi_text and exec=Yojson.Safe.from_string exec_ir_text in
 let circuits=policy_result ~abi ~exec in
 (* The packager embeds the supplied text. Supply only standard JSON rebuilt
    from the parsed execution IR, never the caller's original token stream. *)
 let exec_ir_text=Direct_executor_template.canonical_exec_ir_text exec_ir_text in
 let provable=List.filter(fun(c:Direct_executor_template.circuit)->c.classification="provable")circuits in
 let expected=List.sort String.compare(List.map(fun(c:Direct_executor_template.circuit)->c.compact_name)provable) in
 if List.sort String.compare(List.map fst ir_sources)<>expected then fail "lifecycle-input" "Native IR source set must exactly match provable circuits";
 (* ZKIR v3 (ir-source[v3-generic]) key generation requires a zkir 3.x tool
    binary. A selected profile that still pins a 2.x zkir tool must never
    be invoked on a v3 bundle: fail closed here with an actionable
    diagnostic instead of feeding the wrong format to `zkir compile`.
    A 3.x tool binary in the resolved toolchain proceeds through the
    normal per-circuit loop below. *)
 let v3_sources=List.filter(fun(_,text)->
   try Yojson.Safe.Util.(Yojson.Safe.from_string text|>member "version"|>member "major"|>to_int)=3
   with Yojson.Json_error _|Yojson.Safe.Util.Type_error _->false)ir_sources in
 if v3_sources<>[] && not (String.starts_with ~prefix:"3." toolchain.profile.zkir_version) then
   fail "keygen-unavailable" ("ZKIR v3 key generation is unavailable: ir-source[v3-generic] binary serialization and a pinned zkir 3.x tool binary are not provisioned (selected profile pins " ^ toolchain.profile.zkir_version ^ ")");
 ensure_parent(Filename.dirname output_dir);
 let parent=Unix.realpath(Filename.dirname output_dir) and base=Filename.basename output_dir in
 if base="." || base=".." || base="" then fail "lifecycle-input" "Invalid output destination";
 let dest=Filename.concat parent base in
 let prefix="."^base^".cabol-generation-" in
 let check_destination ()=if exists dest then (
   if (Unix.lstat dest).Unix.st_kind<>Unix.S_LNK then fail "destination-exists" "Existing physical destination is preserved; select an unused output path";
   let target=Unix.readlink dest in
   if not(Filename.is_relative target) || Filename.basename target<>target || not(String.starts_with ~prefix target)
      || (Unix.lstat(Filename.concat parent target)).Unix.st_kind<>Unix.S_DIR then
     fail "destination-foreign" "Output link is not an owned bundle generation";
   ignore(checked_result(Direct_package_check.check ~root:dest))) in
 let lock_path=Filename.concat parent ("."^base^".cabol-lock") in
 if exists lock_path && (Unix.lstat lock_path).Unix.st_kind<>Unix.S_REG then fail "destination-lock" "Output lock is not regular";
 let lock=Unix.openfile lock_path [Unix.O_CREAT;Unix.O_RDWR;Unix.O_CLOEXEC] 0o600 in
 Fun.protect ~finally:(fun()->Unix.close lock)(fun()->
 let path_stat=Unix.lstat lock_path and fd_stat=Unix.fstat lock in
 if path_stat.Unix.st_kind<>Unix.S_REG || path_stat.Unix.st_ino<>fd_stat.Unix.st_ino || path_stat.Unix.st_dev<>fd_stat.Unix.st_dev then
   fail "destination-lock" "Output lock changed while opening";
 (try Unix.lockf lock Unix.F_TLOCK 0 with Unix.Unix_error((Unix.EACCES|Unix.EAGAIN),_,_)->fail "destination-locked" "Another compilation owns this destination");
 check_destination ();
 let stage=Filename.temp_file ~temp_dir:parent prefix "" in Unix.unlink stage;Unix.mkdir stage 0o700;
 let link=stage^".publish" and published=ref false in
 let signal s=if not !published then fail "lifecycle-interrupted" ("Compilation interrupted by signal "^string_of_int s) in
 let previous=List.map(fun s->s,Sys.signal s(Sys.Signal_handle signal))[Sys.sigint;Sys.sigterm] in
 Fun.protect ~finally:(fun()->
   List.iter(fun(s,h)->ignore(Sys.signal s h))previous;
   if exists link then Unix.unlink link;
   if not !published then remove_owned stage)
 (fun()->
   List.iter(fun d->Unix.mkdir(Filename.concat stage d)0o755)["zkir";"keys";"contract";"compiler"];
   let artifacts=ref [] in
   let record circuit path producer tool_sha256=
     let full=Filename.concat stage path in let stat=Unix.lstat full in
     if stat.Unix.st_kind<>Unix.S_REG || stat.Unix.st_size=0 then fail "keygen-output" "Key generation did not produce every nonempty regular asset";
     let sha256=tool_result(Direct_toolchain.file_sha256 full) in
     artifacts:=!artifacts@[{circuit;path;sha256;size=stat.Unix.st_size;producer;tool_sha256}] in
   List.iter(fun(c:Direct_executor_template.circuit)->
     let text=List.assoc c.compact_name ir_sources in
     let j=Yojson.Safe.from_string text in
     let open Yojson.Safe.Util in
     if j|>member "version"|>member "minor"|>to_int <> toolchain.profile.ir_minor then fail "serializer-profile" "IR minor does not match selected profile";
     if j|>member "version"|>member "major"|>to_int <> toolchain.profile.ir_major then fail "serializer-profile" "IR major does not match selected profile";
     let bytes=match Zkir_binary_emit.serialize_json_text text with Ok b->b|Error e->fail e.code e.detail in
     let z="zkir/"^c.compact_name^".bzkir" and p="keys/"^c.compact_name^".prover" and v="keys/"^c.compact_name^".verifier" in
     write(Filename.concat stage z)bytes;
     record c.compact_name z "cabol-ocaml-serializer" None;
     let result=tool_result(Direct_toolchain.run_zkir ~on_diagnostic toolchain
       ~args:["compile";Filename.concat stage z;Filename.concat stage p;Filename.concat stage v]()) in
     (match result.status with Direct_toolchain.Exited 0->()|_->fail "keygen-failed" result.diagnostic);
     if tool_result(Direct_toolchain.file_sha256(Filename.concat stage z))<>hash bytes then fail "keygen-input-changed" "Key generator changed its serializer input";
     record c.compact_name p "zkir" (Some toolchain.sha256);record c.compact_name v "zkir" (Some toolchain.sha256))provable;
   write(Filename.concat stage "contract.midnight-abi.json")abi_text;
   write(Filename.concat stage "contract.midnight-exec.json")exec_ir_text;
   let package_circuits=List.map(fun(c:Direct_executor_template.circuit)->
     let asset suffix=if c.classification="provable" then Some suffix else None in
     Midnight_js_package.{circuit=c.compact_name;bzkir_source=asset("zkir/"^c.compact_name^".bzkir");
       prover_source=asset("keys/"^c.compact_name^".prover");verifier_source=asset("keys/"^c.compact_name^".verifier");
       trusted=c.classification="provable";pure=c.classification="pure";proof=c.classification="provable"})circuits in
   let contract=Yojson.Safe.Util.(exec|>member "contract"|>to_string) in
   Midnight_js_package.emit_package ~output_dir:stage ~contract_name:contract ~backend_mode:"direct-zkir"
     ~ir_minor:toolchain.profile.ir_minor ~ir_major:toolchain.profile.ir_major ~exec_ir_text ~circuits:package_circuits;
   (* Re-read and bind every per-circuit result after packaging, not just names. *)
   List.iter(fun a->if tool_result(Direct_toolchain.file_sha256(Filename.concat stage a.path))<>a.sha256 then fail "artifact-changed" "Generated asset changed during packaging")!artifacts;
   checked_result(Direct_package_check.write_manifest ~root:stage ~source_digest ~toolchain ~circuits);
   let descriptor=checked_result(Direct_package_check.check ~root:stage) in
   sync_tree stage;check_destination ();
   Unix.symlink(Filename.basename stage)link;
   (* The sole publication point. Existing generation remains usable on every
      failure before rename, including interrupts and missing tool output. *)
   with_publication_signals_blocked ~on_diagnostic ~is_committed:(fun () -> !published)
     (fun()->Unix.rename link dest;published:=true);
   (* Post-commit: the bundle is already published, so a parent-dir fsync
      failure must not be reported as an uncommitted Error. Best-effort
      sync only; durability of the rename itself is the caller's OS. *)
   (try sync_dir parent with Unix.Unix_error _ -> ());
   {descriptor;compile_succeeded=true;artifact_ready=true;deployment_ready=provable<>[];proof_verified="not-requested";artifacts= !artifacts})))
let compile ?on_diagnostic ~ir ~abi_text ~toolchain ~source_digest ~output_dir ()=
 guard(fun()->
   let exec_ir_text=Exec_ir_emit.render ir in
   let circuits=policy_result ~abi:(Yojson.Safe.from_string abi_text) ~exec:(Yojson.Safe.from_string exec_ir_text) in
   let names=List.filter_map(fun(c:Direct_executor_template.circuit)->if c.classification="provable" then Some c.compact_name else None)circuits in
   let ir_sources=if names=[] then [] else
     Direct_zkir_emit.official_ir_source_candidate_files ~ir_minor:toolchain.Direct_toolchain.profile.ir_minor ~ir_major:toolchain.Direct_toolchain.profile.ir_major ir
     |>List.filter_map(fun(n,_,s)->if List.mem n names then Some(n,s)else None) in
   match publish_prepared ?on_diagnostic ~abi_text ~exec_ir_text ~ir_sources ~toolchain ~source_digest ~output_dir () with
   | Ok x->x|Error e->raise(Failed e))
