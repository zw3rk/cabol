"""Independent Python hashlib/framing verification of captured SYNTHETIC unit facts.
No OCaml invocation, fixture modification, serializer/library changes or runtime vectors.
"""
from pathlib import Path
import json, hashlib, struct, copy
P=Path(__file__).resolve().parent
ROOTS={'before':'186ef488c04065e684ad29b085a25712e73e69f3cfc6bcec7cfa5099a9108a50','after':'7c7c71fe8d37193f639aecf4fbf4efd29a72a18483048fb72f6d4c4c0e3599e0'}
def sha(b):return hashlib.sha256(b).hexdigest()
def read(p):return json.loads(p.read_text())
def encode(domain,fields):
 return domain+b''.join(struct.pack('>Q',len(k))+k+struct.pack('>Q',len(v))+v for k,v in fields)
def decode(data):
 end=data.index(b'\0')+1;domain=data[:end];fields=[]
 while end<len(data):
  pair=[]
  for _ in range(2):
   assert end+8<=len(data)
   n=struct.unpack_from('>Q',data,end)[0];end+=8
   assert end+n<=len(data)
   pair.append(data[end:end+n]);end+=n
  fields.append(tuple(pair))
 assert end==len(data)
 return domain,fields
def one(fields,key):
 vals=[v for k,v in fields if k==key.encode()];assert len(vals)==1,(key,len(vals));return vals[0].decode()
def change(fields,mapping):
 counts={k:0 for k in mapping};result=[]
 for k,v in fields:
  key=k.decode()
  if key in mapping:v=mapping[key].encode();counts[key]+=1
  result.append((k,v))
 assert all(n==1 for n in counts.values()),counts
 return result
def differences(b,a):
 assert len(b)==len(a)
 result=[]
 for i,((k,v),(ak,av)) in enumerate(zip(b,a)):
  assert k==ak,'tag changed'
  if v!=av:result.append({'pair':i,'tag':k.decode(),'before':v.decode(),'after':av.decode()})
 return result
DOMAINS={'profile':b'cabol.family.route-profile/v2\0','r2-candidate':b'cabol.family.artifact-group/v1\0','r2-accepted':b'cabol.family.accepted-artifact-group/v1\0','r3-set':b'cabol.family.retained-vector-set/v1\0','d3':b'cabol.family.publication-input-d3/v1\0'}
results={};captures={}
for side in ROOTS:
 captures[side]={};results[side]={}
 selected=read(P/side/'selected-vectors.json');assert len(selected)==11
 ids=sorted(r['id'] for r in selected)
 expected={r['id']:'accept' if r['expected']=='success-unit' else 'reject' for r in selected}
 for control in ['baseline','identical','reversed','changed-r4']:
  d=P/side/'captures'/control;m=read(d/'manifest.json');assert m['fixture_kind']=='synthetic unit fixture; no runtime or ledger evidence'
  items={};leafs={}
  for item in m['preimages']:
   name=item['name'];b=(d/(name+'.bin')).read_bytes();domain,fields=decode(b)
   domain_expected=DOMAINS.get(name,b'cabol.family.retained-vector/v1\0' if name.startswith('r3-') else b'cabol.family.cost-serialization/v1\0')
   assert domain==domain_expected
   # Build from typed OCaml append scalars, never from the decoder output.
   typed=[]
   for f in item['typed_append_fields']:
    k=f['tag'].encode();v=f['value'].encode()
    assert k==bytes.fromhex(f['tag_hex']) and v==bytes.fromhex(f['value_hex'])
    assert len(k)==f['tag_length'] and len(v)==f['value_length']
    typed.append((k,v))
   assert typed==fields and bytes.fromhex(item['domain_hex'])==domain
   rebuilt=encode(domain,typed);assert rebuilt==b
   assert len(b)==item['length'];assert sha(b)==item['typed_sha256']==item['ocaml_sha256']
   assert item==read(d/(name+'.typed.json'))
   items[name]={'bytes':b,'domain':domain,'fields':fields,'sha256':sha(b)}
   # Retain decoder result separately from captured typed scalar input.
   (d/(name+'.decoded.json')).write_text(json.dumps({'domain_hex':domain.hex(),'pairs':[{'tag_hex':k.hex(),'value_hex':v.hex()} for k,v in fields],'rebuild_byte_equal':True,'hashlib_sha256':sha(b)},indent=2)+'\n')
  assert len(items)==len(m['preimages'])==27
  for leaf in m['leaves']:
   b=(d/leaf['file']).read_bytes();assert len(b)==leaf['length'] and sha(b)==leaf['sha256']
   leafs[leaf['name']]=dict(leaf,bytes=b)
  assert len(leafs)==len(m['leaves'])==64
  g=leafs['generation']['sha256'];cf=items['r2-candidate']['fields'];af=items['r2-accepted']['fields'];pf=items['profile']['fields']
  assert one(cf,'generation.sha256')==g
  for name in ['source','invalid-source','pretty-uplc','compact-uplc','source-map','fingerprint','blueprint']:
   leaf=leafs[name]
   assert one(cf,name+'.path')==leaf['path']
   assert one(cf,name+'.length')==str(leaf['length'])
   assert one(cf,name+'.sha256')==leaf['sha256'] and leaf['generation_sha256']==g
  assert one(cf,'blueprint.state')=='present'
  assert {k:one(cf,'invalid-source.'+k) for k in ['diagnostic-code','line-start','column-start','line-end','column-end']}=={'diagnostic-code':'PASC-E1001','line-start':'2','column-start':'3','line-end':'2','column-end':'9'}
  assert one(af,'artifact-facts-sha256')==items['r2-candidate']['sha256']
  assert one(af,'route-profile-sha256')==items['profile']['sha256']
  for field in ['language-id','language-version','route-profile-id','cell-id','purpose','operation']:
   assert one(af,field)==one(pf,'identity.'+field.replace('-','_'))
  assert one(af,'specialization')=='none' and one(pf,'identity.specialization_id:none')==''
  assert one(af,'route-profile-id')=='pascard.fc01.claim.compile'
  assert leafs['generation']['bytes']==b'r3-generation-pascard.fc01.claim.compile'
  for id in ids:
   vf=items['r3-'+id]['fields'];rf=items['r4-'+id]['fields']
   assert one(vf,'artifact-group-sha256')==items['r2-accepted']['sha256']
   assert one(vf,'generation-sha256')==g and one(vf,'vector-id')==id
   assert one(vf,'purpose')==one(af,'purpose') and one(vf,'route-profile-id')==one(af,'route-profile-id')
   assert one(vf,'expected')==expected[id]==one(vf,'actual')
   assert [one(vf,k) for k in ['tool-name','tool-version','tool-support']]==['pluc','some:1.2.3','supported']
   for role in ['input','context']:
    leaf=leafs[id+'-'+role]
    assert one(vf,role+'-length')==str(leaf['length']) and one(vf,role+'-sha256')==leaf['sha256']
    assert leaf['generation_sha256']==g and leaf['vector_id']==id
    assert leaf['role']==('retained-input' if role=='input' else 'script-context')
    assert leaf['bytes']==(role+':'+id).encode()
   assert one(rf,'retained-vector-sha256')==items['r3-'+id]['sha256']
   assert [one(rf,k) for k in ['cost-state','cost-memory','cost-ledger-era','cost-reason']]==['measured','some:789','some:conway','none']
   assert one(rf,'cost-cpu')==('some:123457' if control=='changed-r4' and id==selected[0]['id'] else 'some:123456')
   assert one(rf,'cost-model-sha256')=='some:'+leafs['synthetic-cost-model-source-input']['sha256']
   for prefix in ['cost']+['raw-flat','validated-flat','double-cbor']:
    assert [one(rf,prefix+'-tool-'+k) for k in ['name','version','state']]==['pluc','some:2.0.0','available']
   for role in ['raw-flat','validated-flat','double-cbor']:
    leaf=leafs[id+'-'+role]
    assert one(rf,role+'-state')=='observed' and one(rf,role+'-reason')=='none'
    assert one(rf,role+'-length')=='some:'+str(leaf['length']) and one(rf,role+'-sha256')=='some:'+leaf['sha256']
    assert leaf['generation_sha256']==g and leaf['vector_id']==id and leaf['vector_sha256']==items['r3-'+id]['sha256']
    assert leaf['bytes']==role.encode()
  assert sorted(row['vector_id'] for row in m['typed_bindings'])==ids
  for row in m['typed_bindings']:
   assert len(row['serialization_tools'])==3
   id=row['vector_id'];r3=row['r3_tool'];assert r3['generation_sha256']==g and r3['vector_id']==id
   for binding in [row['cost'],row['cost_tool']]+row['serialization_tools']:
    assert binding=={'generation_sha256':g,'vector_id':id,'vector_sha256':items['r3-'+id]['sha256']}
  sf=items['r3-set']['fields'];df=items['d3']['fields']
  set_expected=[(b'artifact-group-sha256',items['r2-accepted']['sha256'].encode())]
  d3_expected=[(b'artifact-group-sha256',items['r2-accepted']['sha256'].encode()),(b'generation-sha256',g.encode()),(b'retained-vector-set-sha256',items['r3-set']['sha256'].encode())]
  for id in ids:
   set_expected += [(b'vector-id',id.encode()),(b'vector-sha256',items['r3-'+id]['sha256'].encode())]
   d3_expected += [(b'vector-id',id.encode()),(b'vector-sha256',items['r3-'+id]['sha256'].encode()),(b'r4-sha256',items['r4-'+id]['sha256'].encode())]
  assert set_expected==sf and d3_expected==df
  assert sha(encode(DOMAINS['d3'],d3_expected))==m['root']
  captures[side][control]=items
  results[side][control]={'root':m['root'],'preimages_verified':len(items),'leaves_verified':len(leafs),'typed_bindings_verified':len(m['typed_bindings'])}
 baseline=captures[side]['baseline']
 assert baseline['d3']['sha256']==ROOTS[side]
 for control in ['identical','reversed']:
  assert all(item['bytes']==captures[side][control][name]['bytes'] for name,item in baseline.items())
 for control in ['identical','reversed','changed-r4']:
  # All exact scalar/binary leaf inputs remain identical; R4 binding digests also unchanged.
  assert read(P/side/'captures/baseline/manifest.json')['leaves']==read(P/side/'captures'/control/'manifest.json')['leaves']
 changed=captures[side]['changed-r4'];id=selected[0]['id']
 delta={name:differences(item['fields'],changed[name]['fields']) for name,item in baseline.items() if item['bytes']!=changed[name]['bytes']}
 assert set(delta)=={'d3','r4-'+id}
 assert delta['r4-'+id]==[{'pair':2,'tag':'cost-cpu','before':'some:123456','after':'some:123457'}]
 assert len(delta['d3'])==1 and delta['d3'][0]['tag']=='r4-sha256'
 results[side]['changed_r4_delta']=delta
 no_nul=encode(baseline['d3']['domain'][:-1],baseline['d3']['fields'])
 assert sha(no_nul) not in ROOTS.values()
 (P/side/'captures/baseline/d3-no-domain-nul.bin').write_bytes(no_nul)
 results[side]['no_domain_nul_sha256']=sha(no_nul)
# Change exactly five source-level descriptor values in BEFORE, then propagate
# only named dependency edges. Nothing is taken from AFTER until each equality check.
b=captures['before']['baseline'];a=captures['after']['baseline'];predicted={}
fields=copy.deepcopy(b['profile']['fields']);indices=[]
for i,(k,v) in enumerate(fields):
 if k==b'slot.path-policy' and v==b'private-route-output':
  indices.append(i);fields[i]=(k,b'private-route-output-leaf-cwd')
assert indices==[28,33,38,43,48]
prop=P/'propagated';prop.mkdir(exist_ok=True)
def predict(name,fields):
 data=encode(b[name]['domain'],fields)
 predicted[name]={'bytes':data,'sha256':sha(data),'fields':fields}
 (prop/(name+'.bin')).write_bytes(data)
 # Only verification reads AFTER, never prediction construction.
 assert data==a[name]['bytes'] and sha(data)==a[name]['sha256'],name
predict('profile',fields)
predict('r2-candidate',b['r2-candidate']['fields'])
predict('r2-accepted',change(b['r2-accepted']['fields'],{'route-profile-sha256':predicted['profile']['sha256']}))
ids=[v.decode() for k,v in b['r3-set']['fields'] if k==b'vector-id']
for id in ids:
 predict('r3-'+id,change(b['r3-'+id]['fields'],{'artifact-group-sha256':predicted['r2-accepted']['sha256']}))
 predict('r4-'+id,change(b['r4-'+id]['fields'],{'retained-vector-sha256':predicted['r3-'+id]['sha256']}))
sf=[];current_id=None
for k,v in b['r3-set']['fields']:
 if k==b'artifact-group-sha256':v=predicted['r2-accepted']['sha256'].encode()
 elif k==b'vector-id':current_id=v.decode()
 elif k==b'vector-sha256':v=predicted['r3-'+current_id]['sha256'].encode()
 sf.append((k,v))
predict('r3-set',sf)
df=[];current_id=None
for k,v in b['d3']['fields']:
 if k==b'artifact-group-sha256':v=predicted['r2-accepted']['sha256'].encode()
 elif k==b'retained-vector-set-sha256':v=predicted['r3-set']['sha256'].encode()
 elif k==b'vector-id':current_id=v.decode()
 elif k==b'vector-sha256':v=predicted['r3-'+current_id]['sha256'].encode()
 elif k==b'r4-sha256':v=predicted['r4-'+current_id]['sha256'].encode()
 df.append((k,v))
predict('d3',df)
assert len(predicted)==27 and predicted['d3']['sha256']==ROOTS['after']
assert read(P/'before/captures/baseline/manifest.json')['leaves']!=read(P/'after/captures/baseline/manifest.json')['leaves'] # R4 vector binding digest changes
bl=read(P/'before/captures/baseline/manifest.json')['leaves'];al=read(P/'after/captures/baseline/manifest.json')['leaves']
for x,y in zip(bl,al):
 assert {k:v for k,v in x.items() if k!='vector_sha256'}=={k:v for k,v in y.items() if k!='vector_sha256'}
 assert (P/'before/captures/baseline'/x['file']).read_bytes()==(P/'after/captures/baseline'/y['file']).read_bytes()
summary={'result':'PASS','fixture_kind':'synthetic unit fixtures; no actual runtime evidence','controls':results,'five_profile_pair_indices':indices,'chain':{name:{'before_length':len(b[name]['bytes']),'after_length':len(a[name]['bytes']),'before_sha256':b[name]['sha256'],'after_sha256':a[name]['sha256'],'changed_fields':differences(b[name]['fields'],a[name]['fields']),'propagation_byte_equal':True} for name in predicted},'preimages_verified':216,'exact_leaf_records_verified':512,'propagated_preimages_equal':27}
(P/'verification.json').write_text(json.dumps(summary,indent=2)+'\n')
print('PASS: 216 typed preimages independently decoded, rebuilt byte-exact and hashlib verified; 512 exact leaf records; 27 five-field-propagated preimages equal current.')
print('Old root:',ROOTS['before']);print('New root:',ROOTS['after'])
print('Canonical-sort/identical positive controls, changed-R4 and no-domain-NUL negative controls: PASS')
