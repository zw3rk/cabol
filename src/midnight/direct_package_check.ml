type error = { code : string; detail : string }
exception Invalid of error
let fail detail = raise(Invalid {code="package-invalid";detail})
let guard f = try Ok(f()) with
  | Invalid e->Error e
  | Sys_error _|Unix.Unix_error _->Error{code="package-io";detail="Cannot read a required regular bundle file"}
  | Yojson.Json_error _|Invalid_argument _|Failure _|End_of_file->Error{code="package-invalid";detail="Malformed package metadata"}
let obj = function `Assoc xs->xs|_->fail "Expected object"
let get k j=match List.assoc_opt k(obj j) with Some v->v|None->fail("Missing "^k)
let str=function `String s->s|_->fail "Expected string"
let ss k j=str(get k j)
let num=function `Int n->n|_->fail "Expected integer"
let nn k j=num(get k j)
let list=function `List xs->xs|_->fail "Expected array"
let ls k j=list(get k j)
let same a b=if a<>b then fail "Inconsistent package metadata"
let unique xs=if List.length xs<>List.length(List.sort_uniq String.compare xs) then fail "Duplicate package field or name"
let rec safe_json=function
 | `Assoc xs->unique(List.map fst xs);List.iter(fun (_,v)->safe_json v)xs
 | `List xs->List.iter safe_json xs|_->()
let digest s=if String.length s<>64 || not(String.for_all(function '0'..'9'|'a'..'f'->true|_->false)s) then fail "Invalid SHA256"
let hash=Cabol_common.Sha256.hex_string
let canonical j=Yojson.Safe.to_string j ^ "\n"
let core=["contract/index.js";"contract.midnight-abi.json";"contract.midnight-exec.json";"compiler/contract-info.json"]
let safe_path p=
 if p="" || not(Filename.is_relative p) || String.contains p '\\' || String.contains p '\000' then fail "Unsafe package path";
 let parts=String.split_on_char '/' p in
 if List.exists(fun p->p=""||p="."||p="..")parts then fail "Unsafe package path";parts
let regular root path=
 let parts=safe_path path in
 let rec walk base=function
  | []->fail "Empty path"
  | [leaf]->let p=Filename.concat base leaf in let st=Unix.lstat p in if st.Unix.st_kind<>Unix.S_REG then fail "Required asset is not a regular file";p,st
  | d::rest->let p=Filename.concat base d in if (Unix.lstat p).Unix.st_kind<>Unix.S_DIR then fail "Internal package directory is not a physical directory";walk p rest in
 walk root parts
let read root path=
 let p,st=regular root path in
 if st.Unix.st_size=0 then fail "Required asset is empty";
 let c=open_in_bin p in Fun.protect ~finally:(fun()->close_in_noerr c)(fun()->
   let opened=Unix.fstat(Unix.descr_of_in_channel c) in
   if opened.Unix.st_ino<>st.Unix.st_ino || opened.Unix.st_dev<>st.Unix.st_dev then fail "Bundle changed while opening";
   really_input_string c opened.Unix.st_size)
let read_prefix root path count=
 let p,_=regular root path in let c=open_in_bin p in
 Fun.protect ~finally:(fun()->close_in_noerr c)(fun()->
   really_input_string c (min count (in_channel_length c)))
let file_record root path=
 let p,st=regular root path in if st.Unix.st_size=0 then fail "Required asset is empty";
 let sha=match Direct_toolchain.file_sha256 p with Ok s->s|Error _->fail "Cannot hash bundle asset" in
 `Assoc["path",`String path;"sha256",`String sha;"size",`Int st.Unix.st_size]
let compiler=`Assoc["name",`String Cabol_common.Cip171.default_compiler;"version",`String Cabol_common.Cip171.default_compiler_version]
let public_profile (t:Direct_toolchain.resolved)=
 let p=t.profile and r=t.profile.runtime in
 let ser_format = if p.ir_major = 3 then "ir-source-v3" else "ir-source-v2" in
 let base=["format",`String "cabol-midnight-profile";"version",`Int 1;"name",`String p.name;"networkId",`String p.network_id;
 "irMinor",`Int p.ir_minor;
 "zkir",`Assoc["path",`Null;"version",`String p.zkir_version;"sha256",`String t.sha256];
 "serializer",`Assoc["kind",`String "cabol-ocaml";"format",`String ser_format;"major",`Int p.ir_major;"minor",`Int p.ir_minor;"revision",`String p.serializer_revision];
 "runtime",`Assoc["nodeMajor",`Int r.node_major;"compactRuntime",`String r.compact_runtime;"compactJs",`String r.compact_js;"midnightJs",`String r.midnight_js;"walletFacade",`String r.wallet_facade;"proofServer",`String r.proof_server];
 "timeouts",`Assoc["toolSeconds",`Int p.tool_seconds]] in
 (* WP2: ledgerVersion/zkirVersion + era tags ride the manifest only on the
    explicit v3/v9 path; the default v8 profile shape stays byte-identical. *)
 if p.ir_major = 3 then
   `Assoc (base @ ["irMajor",`Int p.ir_major;"ledgerVersion",`String p.ledger_version;
     "era",`String "V3_ledger9";
     "zkirVersion",`String p.zkir_version;
     "eraTags",`List (List.map (fun tag -> `String tag) Official_external_contract.v9_tags)])
 else `Assoc base
let validate_profile j=
 let names = List.map fst(obj j) in
 let allowed_v8=["format";"version";"name";"networkId";"irMinor";"zkir";"serializer";"runtime";"timeouts"] in
 let allowed_v9=allowed_v8 @ ["irMajor";"ledgerVersion";"era";"zkirVersion";"eraTags"] in
 let sorted = List.sort String.compare names in
 let is_v9_shape = sorted = List.sort String.compare allowed_v9 in
 if sorted <> List.sort String.compare allowed_v8 && not is_v9_shape then
   fail "Unexpected profile fields";
 (* Era metadata coupling: the v9 field shape is present iff irMajor = 3,
    and every era-carrying field must value-agree with the nested
    serializer/tool profile. A v9-shaped profile with irMajor 2, a bogus
    era/eraTags, or a zkirVersion that disagrees with zkir.version is a
    forged/mismatched bundle, not a v8 profile with extra fields. *)
 (if is_v9_shape then (
   same(nn "irMajor" j)3;
   same(nn "major" (get "serializer" j))3;
   same(ss "era" j)"V3_ledger9";
   same(ls "eraTags" j)(List.map (fun tag->`String tag) Official_external_contract.v9_tags);
   same(ss "zkirVersion" j)(ss "version"(get "zkir" j));
   (match Official_external_contract.era_of_zkir_version(ss "zkirVersion" j)with
    | Some Official_external_contract.V3_ledger9->()
    | _->fail "Era metadata inconsistent with ZKIR version");
   (match Official_external_contract.era_of_ledger_version(ss "ledgerVersion" j)with
    | Some Official_external_contract.V3_ledger9->()
    | _->fail "Era metadata inconsistent with ledger version"))
  else (
   match List.assoc_opt "irMajor"(obj j)with
   | None->()
   | Some(`Int n)->same n 2
   | Some _->fail "Expected integer"));
 same(get "path" (get "zkir" j)) `Null;digest(ss "sha256"(get "zkir" j));
 same(List.sort String.compare(List.map fst(obj(get "zkir" j)))) ["path";"sha256";"version"];
 same(List.sort String.compare(List.map fst(obj(get "runtime" j)))) ["compactJs";"compactRuntime";"midnightJs";"nodeMajor";"proofServer";"walletFacade"];
 same(List.sort String.compare(List.map fst(obj(get "serializer" j)))) ["format";"kind";"major";"minor";"revision"];
 same(List.map fst(obj(get "timeouts" j))) ["toolSeconds"];
 match Direct_toolchain.profile_of_json j with Ok p->p|Error _->fail "Unsupported public tool profile"
let validate_profile_result j=guard(fun()->validate_profile j)
let manifest ~contract ~source_digest ~profile ~circuits ~files ~map_capability=
 let base=["format",`String "cabol-midnight-product-manifest";"version",`Int 1;
 "target",`String "MIDNIGHT-ZKIR-V1";"contract",`String contract;"backendMode",`String "direct-zkir";
 "compiler",compiler;"executor",Direct_executor_template.identity;"profile",profile;
 "sourceDigestSha256",`String source_digest;"circuits",`List(List.map Direct_executor_template.circuit_json circuits)] in
 let base=match map_capability with None->base | Some cap->base@["mapCapability",cap] in
 `Assoc(base@["files",`List files])
let write_manifest ~root ~source_digest ~toolchain ~circuits=guard(fun()->
 digest source_digest;
 let abi=Yojson.Safe.from_string(read root "contract.midnight-abi.json") in
 let exec=Yojson.Safe.from_string(read root "contract.midnight-exec.json") in
 let derived_circuits, derived_capability=
   match Midnight_map_policy.validate_for_product ~abi ~exec with
   | Ok value -> value
   | Error e -> fail e.detail in
 if derived_circuits <> circuits then fail "Conflicting circuit set";
 let paths=List.sort String.compare(core@List.concat_map Direct_executor_template.required_assets derived_circuits) in
 let files=List.map(file_record root)paths in
 let j=manifest ~contract:(ss "contract" exec) ~source_digest ~profile:(public_profile toolchain) ~circuits:derived_circuits ~files ~map_capability:derived_capability in
 let c=open_out_bin(Filename.concat root "manifest.json") in
 Fun.protect ~finally:(fun()->close_out_noerr c)(fun()->output_string c(canonical j);flush c;Unix.fsync(Unix.descr_of_out_channel c)))
let check ~root=guard(fun()->
 let root=Unix.realpath root in if (Unix.lstat root).Unix.st_kind<>Unix.S_DIR then fail "Bundle root is not a directory";
 let manifest_text=read root "manifest.json" in
 if String.length manifest_text>4*1024*1024 then fail "Manifest exceeds supported size";
 let m=Yojson.Safe.from_string manifest_text in safe_json m;
 same(ss "format" m)"cabol-midnight-product-manifest";same(nn "version" m)1;
 same(get "compiler" m)compiler;same(get "executor" m)Direct_executor_template.identity;
 let profile=validate_profile(get "profile" m) in digest(ss "sourceDigestSha256" m);
 let files=ls "files" m in let paths=List.map(ss "path")files in unique paths;
 same paths(List.sort String.compare paths);
 List.iter(fun row->let p=ss "path" row in ignore(safe_path p);digest(ss "sha256" row);
   same row(file_record root p))files;
 let abi_text=read root "contract.midnight-abi.json" and exec_text=read root "contract.midnight-exec.json" in
 let abi=Yojson.Safe.from_string abi_text and exec=Yojson.Safe.from_string exec_text in
 let circuits, derived_capability=
   match Midnight_map_policy.validate_for_product ~abi ~exec with
   | Ok value -> value
   | Error e -> fail e.detail in
 let expected_paths=List.sort String.compare(core@List.concat_map Direct_executor_template.required_assets circuits) in same paths expected_paths;
 (* Required directories contain exactly their generated files; unrelated root
    documents do not create fictitious circuits. No internal symlink is followed. *)
 List.iter(fun dir->
   let full=Filename.concat root dir in if Sys.file_exists full then (
     if (Unix.lstat full).Unix.st_kind<>Unix.S_DIR then fail "Generated directory is not physical";
     let present=Array.to_list(Sys.readdir full)|>List.map(fun n->dir^"/"^n)|>List.sort String.compare in
     let expected=List.filter(fun p->Filename.dirname p=dir)expected_paths in same present expected)) ["zkir";"keys";"contract";"compiler"];
 let expected_manifest=manifest ~contract:(ss "contract" exec) ~source_digest:(ss "sourceDigestSha256" m) ~profile:(get "profile" m) ~circuits ~files ~map_capability:derived_capability in
 same manifest_text(canonical expected_manifest);
 let js=Direct_executor_template.render ~contract_name:(ss "contract" exec) ~exec_ir_text:exec_text ~circuits in
 same(read root "contract/index.js")js;
 let info=Yojson.Safe.from_string(read root "compiler/contract-info.json") in safe_json info;
 same(ss "format" info)"cabol-midnight-contract-info";same(nn "version" info)1;
 same(List.sort String.compare(List.map fst(obj info)))
   (List.sort String.compare["format";"version";"contractName";"compiler";"entrypoint";"entrypointDigestSha256";"execIrDigestSha256";"executor";"circuits";"proofBundleAvailable";"witnesses"]);
 same(get "witnesses" info)(`String "not-included-dapp-provided");
 same(get "proofBundleAvailable" info)(`Bool(circuits<>[] && List.for_all(fun(c:Direct_executor_template.circuit)->c.classification="provable")circuits));
 same(ss "contractName" info)(ss "contract" exec);same(ss "entrypoint" info)"contract/index.js";
 same(ss "entrypointDigestSha256" info)(hash js);same(ss "execIrDigestSha256" info)(hash exec_text);
 same(get "executor" info)Direct_executor_template.identity;
 let ci=get "compiler" info in same(ss "name" ci)(ss "name" compiler);same(ss "version" ci)(ss "version" compiler);
 same(ss "midnightBackendMode" ci)"direct-zkir";same(nn "irMinorVersion" ci)profile.ir_minor;
 (match List.assoc_opt "irMajorVersion" (obj ci) with
  | None -> same profile.ir_major 2
  | Some (`Int n) -> same n profile.ir_major
  | Some _ -> fail "Expected integer");
 let info_circuits=ls "circuits" info in same(List.map(ss "compactName")info_circuits)(List.map(fun(c:Direct_executor_template.circuit)->c.compact_name)circuits);
 List.iter2(fun (c:Direct_executor_template.circuit) row->
   same(get "trustedForCurrentCompile" row)(`Bool(c.classification="provable"));
   same(List.sort String.compare(List.map fst(obj row))) ["compactName";"proof";"proverKey";"pure";"trustedForCurrentCompile";"verifierKey";"zkir"];
   same(get "pure" row)(`Bool(c.classification="pure"));same(get "proof" row)(`Bool(c.classification="provable"));
   List.iter(fun (key,path)->let asset=get key row in
     if c.classification="provable" then (
       same(get "available" asset)(`Bool true);same(ss "path" asset)path;
       let record=List.find(fun r->ss "path" r=path)files in same(ss "digestSha256" asset)(ss "sha256" record))
     else (same(get "available" asset)(`Bool false);same(get "path" asset)`Null;same(get "digestSha256" asset)`Null))
   ["zkir","zkir/"^c.compact_name^".bzkir";"proverKey","keys/"^c.compact_name^".prover";"verifierKey","keys/"^c.compact_name^".verifier"];
   if c.classification="provable" then (
     let bytes=read_prefix root ("zkir/"^c.compact_name^".bzkir") 64 in
     let prefix=if profile.ir_major=3 then "midnight:ir-source[v3-generic]:" else if profile.ir_minor=0 then "midnight:ir-source[v2]:" else "midnight:ir-source[v2-generic]:\001" in
     if not(String.starts_with ~prefix bytes) then fail "Wrong binary ZKIR version";
     let prover_prefix=if profile.ir_major=3 then "midnight:prover-key[v7](ir-source[v3-generic]):" else if profile.ir_minor=0 then "midnight:prover-key[v7](ir-source[v2]):" else "midnight:prover-key[v7](ir-source[v2-generic]):" in
     if not(String.starts_with ~prefix:prover_prefix (read_prefix root ("keys/"^c.compact_name^".prover") 80)) then fail "Wrong prover key version";
     let verifier_prefix=if profile.ir_major=3 then "midnight:verifier-key[v4]:" else "midnight:verifier-key[v6]:" in
     if not(String.starts_with ~prefix:verifier_prefix (read_prefix root ("keys/"^c.compact_name^".verifier") 80)) then fail "Wrong verifier key version")) circuits info_circuits;
 (* Recheck each identity after structural validation, including the manifest.
    Runtime consumers repeat this at import/use. *)
 List.iter(fun r->same r(file_record root(ss "path" r)))files;same(read root "manifest.json")manifest_text;
 `Assoc["format",`String "cabol-midnight-validated-bundle";"version",`Int 1;"root",`String root;
 "packageDigest",`String(hash manifest_text);"manifest",m;"files",`List files;"circuits",get "circuits" m])
