from pathlib import Path
import subprocess,hashlib,json,os,time
OUT=Path(__file__).resolve().parent
h=lambda b:hashlib.sha256(b).hexdigest()
env=dict(os.environ);env['OCAMLPATH']=str(OUT/'installed/lib')+':'+env.get('OCAMLPATH','')
# Dune is not invoked. Installed common is frozen into our private library copy.
for side in ['before','after']:
 d=OUT/side
 b=(d/'original-concatenated.ml').read_bytes()+b'\n'+(d/'copied_serializers.ml.inc').read_bytes()+b'\n'+(OUT/'dumper.ml.inc').read_bytes()
 (d/'cabol_family_evidence_d3_input_testable.ml').write_bytes(b)
 driver=d/'source/test/family/test_receipt_d3_input.ml'
 (d/'test_receipt_d3_input.ml').write_bytes(driver.read_bytes())
 for kind,cmd,cwd in [('build',['ocamlfind','ocamlopt','-package','cabol.common,yojson,unix,ounit2','-linkpkg','cabol_family_evidence_d3_input_testable.ml','test_receipt_d3_input.ml','-o','test.exe'],d),('run',[str(d/'test.exe'),'-runner','sequential','-output-file',str(d/'oUnit-$(suite_name)-$(shard_id).log')],d/'source')]:
  cmd=['timeout','--kill-after=5s','120s']+cmd
  capture=d/'captures'
  if kind=='run':capture.mkdir();env['CABOL_D3_DIAG_DIR']=str(capture)
  else:env.pop('CABOL_D3_DIAG_DIR',None)
  started=time.monotonic()
  with (d/(kind+'.stdout')).open('wb') as out,(d/(kind+'.stderr')).open('wb') as err:
   p=subprocess.run(cmd,cwd=cwd,env=env,stdout=out,stderr=err)
  record={'command':cmd,'cwd':str(cwd),'exit':p.returncode,'elapsed':time.monotonic()-started,'OCAMLPATH':env['OCAMLPATH'],'CABOL_D3_DIAG_DIR':env.get('CABOL_D3_DIAG_DIR'),'source_sha256':h(b),'driver_sha256':h(driver.read_bytes())}
  for stream in ['stdout','stderr']:record[stream+'_sha256']=h((d/(kind+'.'+stream)).read_bytes())
  if (d/'test.exe').exists():record['binary_sha256']=h((d/'test.exe').read_bytes())
  (d/(kind+'.json')).write_text(json.dumps(record,indent=2)+'\n')
  print(side,kind,'exit',p.returncode,'seconds',record['elapsed'],flush=True)
  print((d/(kind+'.stdout')).read_text()[-2500:],flush=True)
  print((d/(kind+'.stderr')).read_text()[-2500:],flush=True)
  if kind=='build' and p.returncode:raise SystemExit(p.returncode)
  if kind=='run' and p.returncode!=(0 if side=='before' else 1):raise SystemExit('unexpected suite outcome')
