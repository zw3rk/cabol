"""Two finite, source-authenticated Stage 1 subjects."""
import hashlib, subprocess, json, tempfile
from pathlib import Path
from schema import strict_contract, TABLES
from checker_contract import Accepted, Rejected
ROOT=Path(__file__).resolve().parents[4]
def _id(domain, text): return hashlib.sha256((domain+'\0'+text).encode()).hexdigest()
def load_authority():
    source=ROOT/'test/family/host_evidence/syntax/applications_and_metadata.ml'; data=source.read_bytes()
    dune=ROOT/'test/family/host_evidence/dune/dir_collision_a/dune'; ddata=dune.read_bytes()
    return {'source':source,'source_bytes':data,'source_sha256':hashlib.sha256(data).hexdigest(),'dune':dune,'dune_sha256':hashlib.sha256(ddata).hexdigest()}
def make_honest_certificate(authority):
    with tempfile.TemporaryDirectory() as td:
        report=Path(td)/'r.json'; rel='test/family/host_evidence/syntax/applications_and_metadata.ml'
        subprocess.run([str(ROOT/'_build/default/scripts/host_evidence/host_evidence_main.exe'),'generate',str(ROOT),str(report),rel],check=True)
        host=json.loads(report.read_text())['hosts'][0]
    source={'id':_id('source',str(authority['source'])),'repo_path':rel,'git_mode':'100644','git_oid':subprocess.run(['git','hash-object',str(authority['source'])],capture_output=True,text=True,check=True).stdout.strip(),'sha256':authority['source_sha256'],'bytes':len(authority['source_bytes'])}
    hid=_id('host',source['id']+'\0implementation'); node=host['nodes'][0]['node']; nid=_id('node',json.dumps(node,sort_keys=True))
    cert={'schema':'host-evidence-h1-contract-v1','authority_ref':_id('authority',authority['source_sha256']),'toolchain_ref':_id('toolchain','ocaml-5.3-dune-3.18'),**{name:[] for name in TABLES}}
    cert['physical_sources']=[source]; cert['hosts']=[{'id':hid,'source_id':source['id'],'kind':'implementation'}]
    cert['nodes']=[{'id':nid,'host':hid,'path':node['path'],'constructor':node['constructor'],'span':node['span'],'children':[]}]
    return cert
def check_stage1(authority, candidate):
    strict_contract(candidate); source=candidate['physical_sources'][0]
    if source['sha256'] != authority['source_sha256'] or source['bytes'] != len(authority['source_bytes']): return Rejected('semantic','SOURCE_FACT_MISMATCH','direct','source')
    return Accepted('direct',())
