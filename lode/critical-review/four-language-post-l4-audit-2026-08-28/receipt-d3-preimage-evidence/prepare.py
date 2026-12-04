from pathlib import Path
import subprocess,json,hashlib,shutil,re,os
ROOT=Path('/Users/angerman/Projects/zw3rk/cabol-four-language-final-20260908')
OUT=Path('/private/tmp/cabol-completion-20260908/receipt-d3-preimage-diagnosis')
REVS={'before':'a43ba5f273fca32133c0e7b2c3bcede4432303ab','after':'f7c6e047e6c42c86daef2795158a3109ce7a8f8e'}
FILES=['src/family_evidence/cabol_family_evidence.ml']+[f'test/family/receipt_{n}_test_seam.ml.inc' for n in ['r1a1','r2','r3','r4','d3_input']]
def git(*args):return subprocess.check_output(['git','-C',str(ROOT),*args])
def sha(b):return hashlib.sha256(b).hexdigest()
def extract(s,name):
 m=re.search(r'^  let '+re.escape(name)+r'\b',s,re.M);assert m,name
 e=re.search(r'^  (?:let |module |type |end\b)',s[m.end():],re.M)
 return s[m.start():m.end()+e.start()].rstrip()+'\n'
final='''Option.get
      (Sha256_hex.of_string
         (Cabol_common.Sha256.hex_string (Buffer.contents buffer)))'''
attest={}
installed=ROOT/'_build/install/default/lib/cabol'
lib=OUT/'installed/lib/cabol';lib.mkdir(parents=True)
shutil.copy2(installed/'META',lib/'META')
shutil.copytree(installed/'common',lib/'common',symlinks=False)
for p in sorted((installed/'common').rglob('*')):
 if p.is_file():
  rel=p.relative_to(installed).as_posix();cop=lib/rel
  assert p.read_bytes()==cop.read_bytes()
  attest[rel]={'sha256':sha(p.read_bytes()),'resolved':str(p.resolve()),'length':p.stat().st_size}
assert git('diff','33e070788278e87b6b47f7fd66416b512d15ea4b',REVS['after'],'--','src/common')==b''
for p in (ROOT/'src/common').glob('*.ml'):
 q=installed/'common'/p.name
 if q.exists():assert q.read_bytes()==git('show',REVS['after']+':'+p.relative_to(ROOT).as_posix())
(OUT/'installed-attestation.json').write_text(json.dumps({'install_manifest':json.loads(Path('/private/tmp/cabol-completion-20260908/four-language-final-install-results.json').read_text()),'common_source_unchanged_install_head_to_current':True,'installed_ml_match_current':True,'copied_files':attest,'meta_sha256':sha((lib/'META').read_bytes())},indent=2)+'\n')
for side,rev in REVS.items():
 d=OUT/side;d.mkdir();sources={}
 for f in FILES+['test/family/test_receipt_d3_input.ml','test/family/frozen_semantic_cases.json','dune-project','src/common/sha256.ml']:
  b=git('show',rev+':'+f);p=d/'source'/f;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b);sources[f]={'length':len(b),'sha256':sha(b),'git_blob':git('rev-parse',rev+':'+f).decode().strip()}
 s=(d/'source'/FILES[0]).read_text()
 modules={}
 for alias,mod in [('P','Route_profile_d1_internal'),('R2','Artifact_receipt_r2_internal'),('R3','Retained_vector_r3_internal'),('R4','Cost_serialization_r4_internal'),('D3','Publication_input_d3_internal')]:
  start=s.index('module '+mod+' = struct');end=s.index('\nend\n',start)+5;modules[alias]=s[start:end]
 # Every production byte and each original test seam stays unchanged. Only append diagnostics.
 frame='''module Diag_frame = struct
  module Original_buffer = Buffer
  module Buffer = struct
    type t = { raw : Original_buffer.t; mutable fields : (string * string) list }
    let create n = { raw = Original_buffer.create n; fields = [] }
    let add_string b s = Original_buffer.add_string b.raw s
    let add_char b c = Original_buffer.add_char b.raw c
    let contents b = Original_buffer.contents b.raw
    let record b tag value = b.fields <- (tag,value) :: b.fields
  end
'''+extract(modules['R2'],'append_u64')+extract(modules['R2'],'append_part').replace('let append_part buffer tag value =','let append_part buffer tag value =\n    Buffer.record buffer tag value;')+'''  let finish buffer = Buffer.contents buffer, List.rev buffer.Buffer.fields
end
'''
 defs={'P':['canonical_profile_transcript'],'R2':['append_file','group_digest','accepted_group_digest'],'R3':['vector_digest','complete_digest'],'R4':['append_tool','append_serialization','receipt_digest'],'D3':['fact_root']}
 diag=frame;transforms={}
 for alias,names in defs.items():
  mod={'P':'Route_profile_d1_internal','R2':'Artifact_receipt_r2_internal','R3':'Retained_vector_r3_internal','R4':'Cost_serialization_r4_internal','D3':'Publication_input_d3_internal'}[alias]
  diag+=f'module Diag_{alias} = struct\n  open {mod}\n  include Diag_frame\n'
  for name in names:
   original=extract(modules[alias],name);new=original.replace(final,'finish buffer').replace('digest_buffer buffer','finish buffer').replace('Bytes.of_string (Buffer.contents buffer)','finish buffer')
   diag+=new
   transforms[alias+'.'+name]={'original_sha256':sha(original.encode()),'copy_sha256':sha(new.encode()),'change':'final digest/bytes return replaced by finish only' if new!=original else 'verbatim helper'}
  diag+='end\n'
 (d/'copied_serializers.ml.inc').write_text(diag)
 (d/'source-manifest.json').write_text(json.dumps({'revision':rev,'sources':sources,'serializer_copies':transforms,'modules_sha256':{k:sha(v.encode()) for k,v in modules.items()}},indent=2)+'\n')
 (d/'original-concatenated.ml').write_bytes(b''.join((d/'source'/f).read_bytes() for f in FILES))
 data=json.loads((d/'source/test/family/frozen_semantic_cases.json').read_text())
 selected=[{k:r[k] for k in ['id','policy','variant','expected']} for cat in ['semantic_cases','abi_cases'] for r in data[cat] if r['policy']=='FC01' and r['variant']=='vesting-claim']
 (d/'selected-vectors.json').write_text(json.dumps(selected,indent=2)+'\n')
print('Prepared immutable source copies, exact serializer copies, final installed common library snapshot; no build.')
