from pathlib import Path
import os,json,subprocess,hashlib,time
root=Path('/private/tmp/cabol-completion-20260908')
out=root/'karda-final-independent-astra-review';ev=root/'karda-final-artifacts';api=root/'karda-final-api-comparison'
runs=json.loads((ev/'runs.json').read_text())
envs={s:dict(os.environ,OCAMLPATH=next(r['OCAMLPATH'] for r in runs if r['label']==s+'-compile')) for s in ['baseline','candidate']}
for side,env in envs.items():
 env["CAML_LD_LIBRARY_PATH"]=str(Path(env["OCAMLPATH"].split(":")[0])/"stublibs")+":"+env.get("CAML_LD_LIBRARY_PATH", "")
records=[]
def run(label,argv,cwd,side):
 cmd=['timeout','--kill-after=5s','120s']+argv
 start=time.monotonic();p=subprocess.run(cmd,cwd=cwd,env=envs[side],capture_output=True,timeout=130)
 (out/(label+'.stdout')).write_bytes(p.stdout);(out/(label+'.stderr')).write_bytes(p.stderr)
 records.append(dict(label=label,argv=cmd,cwd=str(cwd),side=side,exit=p.returncode,seconds=time.monotonic()-start,stdout_sha256=hashlib.sha256(p.stdout).hexdigest(),stderr_sha256=hashlib.sha256(p.stderr).hexdigest()))
 (out/'client-boundary-runs.json').write_text(json.dumps(records,indent=2)+'\n')
 print(label,p.returncode,p.stderr.decode().splitlines()[-2:],flush=True)
 return p
for mod,source in [('Fc05_cps','let () = print_int Cabol_karda.Fc05_cps.max_rows\n'),('Smoke','let () = print_endline Cabol_karda.Smoke.language_id\n')]:
 dirs={s:out/(mod+'-'+s) for s in ['baseline','candidate']}
 for side,d in dirs.items():
  d.mkdir(exist_ok=True);(d/'client.ml').write_text(source)
  p=run(mod+'-'+side+'-compile',['ocamlfind','ocamlc','-package','cabol.karda','-c','client.ml'],d,side)
  assert p.returncode==0
  p=run(mod+'-'+side+'-link',['ocamlfind','ocamlc','-package','cabol.karda','-linkpkg','-o','client.byte','client.cmo'],d,side)
  assert p.returncode==0
  p=run(mod+'-'+side+'-run',['ocamlrun','client.byte'],d,side)
  assert p.returncode==0
 p=run(mod+'-stale-client-candidate-link',['ocamlfind','ocamlc','-package','cabol.karda','-linkpkg','-o','stale.byte',str(dirs['baseline']/'client.cmo')],dirs['candidate'],'candidate')
 assert p.returncode!=0 and b'make inconsistent assumptions over interface' in p.stderr and ('Cabol_karda__'+mod).encode() in p.stderr,p.stderr
# Independently regenerate complete inferred interfaces using the retained exact commands and corresponding package roots.
for key,r in json.loads((api/'inferred-results.json').read_text()).items():
 side,mod=key.split('/');cmd=r['command'][3:]
 p=run(side+'-'+mod+'-inference',cmd,out,side)
 assert p.returncode==0
 assert len(p.stdout)==r['bytes'] and hashlib.sha256(p.stdout).hexdigest()==r['sha256']
 assert p.stdout==(api/side/(mod+'.inferred.mli')).read_bytes()
print('PASS: both old clients link/run on baseline, both rebuilt clients link/run on candidate; both stale clients reject candidate with the named changed interface. Four complete inferred interfaces reproduced.')
