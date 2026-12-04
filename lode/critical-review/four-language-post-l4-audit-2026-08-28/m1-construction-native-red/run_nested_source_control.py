"""CONTROLLER ONLY: six bounded CLI runs after native slot release.
No Dune build. Outputs stay in this review evidence directory.
Ownership is checked separately; a successful compiler exit is not a pass.
"""
from pathlib import Path
import hashlib,json,subprocess,time
OUT=Path(__file__).resolve().parent
ROOT=Path('/Users/angerman/Projects/zw3rk/cabol-scalar-authored-use-repair-20260908')
AUTHOR=OUT.parent/'scalar-authored-use-repair-evidence'
records=[]
for item in json.loads((OUT/'nested-source-inputs.json').read_text()):
    source=Path(item['path']);assert hashlib.sha256(source.read_bytes()).hexdigest()==item['sha256']
    for version,binary in [('6cd','baseline6cd-cabol'),('c57','repaired-cabol')]:
        d=OUT/'nested-native'/version;d.mkdir(parents=True,exist_ok=True)
        output=d/(item['case']+'.uplc')
        argv=['timeout','--kill-after=5s','30s',str(AUTHOR/binary),'compile',str(source),'-o',str(output),'--source-map','-O','1']
        begin=time.monotonic();r=subprocess.run(argv,cwd=ROOT,capture_output=True,timeout=40)
        output.with_suffix('.stdout').write_bytes(r.stdout);output.with_suffix('.stderr').write_bytes(r.stderr)
        row={'case':item['case'],'version':version,'argv':argv,'cwd':str(ROOT),'exit':r.returncode,'seconds':time.monotonic()-begin,'binary_sha256':hashlib.sha256((AUTHOR/binary).read_bytes()).hexdigest()}
        for p in [source,output,Path(str(output)+'.map')]:
            if p.exists():row[str(p)]={'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
        records.append(row);(OUT/'nested-native-results.json').write_text(json.dumps(records,indent=2)+'\n')
        print(item['case'],version,'compiler exit',r.returncode,flush=True)
        if r.returncode:raise SystemExit(r.returncode)
