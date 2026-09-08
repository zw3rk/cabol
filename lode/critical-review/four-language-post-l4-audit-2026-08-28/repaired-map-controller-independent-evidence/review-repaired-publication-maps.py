from pathlib import Path
import collections,difflib,hashlib,importlib.util,json,os,sys
p=Path('/private/tmp/cabol-completion-20260908/repaired-integrated-publication-proposal')
r=Path('/Users/angerman/Projects/zw3rk/cabol')
a=p/'generation-a/tree'; b=p/'generation-b/tree'; out=p.parent/'repaired-map-controller-independent-evidence'; out.mkdir(exist_ok=True)
def sha(data):return hashlib.sha256(data).hexdigest()
manifest={'files': []} # Author final dossier manifest pending; verify all raw generation and delta rows below.
plan=json.loads((p/'plan.json').read_bytes()); delta=json.loads((p/'delta.json').read_bytes())
for generation,tree in [('a',a),('b',b)]:
 results=json.loads((p/f'generation-{generation}/results.json').read_bytes())
 assert len(results['records'])==len(plan['rows'])==169
 for item,row in zip(results['records'],plan['rows']):
  assert item['id']==row['id'] and item['exit']==0 and item['status']=='finished'
  assert item['argv'][1:]==row['argv_after_executable']
  for art in item['artifacts']:
   raw=(tree/art['path']).read_bytes();assert sha(raw)==art['sha256'] and len(raw)==art['bytes']
for row in plan['rows']:
 assert sha((r/row['source']).read_bytes())==row['source_sha256']
 assert (a/row['source']).read_bytes()==(r/row['source']).read_bytes()==(b/row['source']).read_bytes()
 for baseline in row['baseline_files']:
  data=(r/baseline['path']).read_bytes();assert sha(data)==baseline['sha256'] and len(data)==baseline['bytes']
 for path in [row['output'],row['output']+'.map']:
  assert (a/path).read_bytes()==(b/path).read_bytes(),path
 assert (a/row['output']).read_bytes()==(r/row['output']).read_bytes()
# Independent decoding, including state reset/persistence rules.
alphabet='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
def decode(doc):
 result=[];source=line=column=name=0
 for gl,encoded in enumerate(doc['mappings'].split(';')):
  gc=0
  for segment in encoded.split(',') if encoded else []:
   fields=[];value=shift=0
   for ch in segment:
    x=alphabet.index(ch);value|=(x&31)<<shift
    if x&32:shift+=5
    else:
     fields.append(-(value>>1) if value&1 else value>>1);value=shift=0
   assert shift==0 and len(fields) in [1,4,5]
   gc+=fields[0]
   if len(fields)==1: result.append((gl,gc,None,None,None,None));continue
   source+=fields[1];line+=fields[2];column+=fields[3];n=None
   if len(fields)==5:name+=fields[4];n=doc['names'][name]
   result.append((gl,gc,doc['sources'][source],line,column,n))
 return result
spec=importlib.util.spec_from_file_location('existing_audit',r/'scripts/check_golden_sourcemap_candidates.py');m=importlib.util.module_from_spec(spec);sys.modules[spec.name]=m;spec.loader.exec_module(m)
os.chdir(a)
patch=[];changed=[];occurrences=[];names=collections.Counter();fields=collections.Counter();position_maps=set()
for row in delta['rows']:
 old=(r/row['tracked_path']).read_bytes();new=(a/row['candidate_path']).read_bytes()
 assert (len(old),sha(old),len(new),sha(new),old!=new)==(row['old_bytes'],row['old_sha256'],row['new_bytes'],row['new_sha256'],row['changed']),row['tracked_path']
 if row['changed']:
  assert row['tracked_path'].endswith(('.uplc.map','.uplc.map.golden'))
  changed.append(row['tracked_path'])
  patch.extend(line if line.endswith('\n') else line+'\n\\ No newline at end of file\n' for line in difflib.unified_diff(old.decode().splitlines(True),new.decode().splitlines(True),fromfile='a/'+row['tracked_path'],tofile='b/'+row['tracked_path']))
 if '.map' not in row['tracked_path']:assert old==new;continue
 before=json.loads(old);after=m.load_strict_json(a/row['candidate_path']);aa=decode(before);bb=decode(after)
 assert aa==m.decode_mappings(before) and bb==m.decode_mappings(after)
 assert len(aa)==len(bb) and [s[:2] for s in aa]==[s[:2] for s in bb]
 changed_fields=sorted(k for k in set(before)|set(after) if before.get(k)!=after.get(k))
 if row['changed']:assert changed_fields==row['changed_map_fields'];fields[','.join(changed_fields)]+=1
 assert before['sources']==after['sources'] and after['file']==row['argv_after_executable'][row['argv_after_executable'].index('-o')+1]
 if row['candidate_path'] in position_maps:continue
 position_maps.add(row['candidate_path']);m.validate_original_positions(Path(row['candidate_path']),bb);m.validate_generated_positions(Path(row['candidate_path']),bb,(a/row['candidate_path'][:-4]).read_bytes())
 generated=(a/row['candidate_path'][:-4]).read_bytes().splitlines()
 for index,(x,y) in enumerate(zip(aa,bb)):
  if x==y:continue
  names[(x[5],y[5])]+=1
  def origin(s):
   src,ol,oc,n=s[2:];line=(a/src).read_bytes().splitlines()[ol] if src else b''
   return {'source':src,'line':ol,'column':oc,'name':n,'line_text':line.decode(),'suffix':line[oc:].decode() if oc is not None else ''}
  occurrences.append({'path':row['candidate_path'],'segment_index':index,'generated_line':y[0],'generated_column':y[1],'generated_suffix':generated[y[0]][y[1]:y[1]+150].decode(),'old':origin(x),'new':origin(y)})
assert len(changed)==251 and len(set(changed))==251
assert ''.join(patch).encode()==(p/'PROPOSED-REPAIRED-PUBLICATION-MAPS.patch').read_bytes()
assert sha(''.join(patch).encode())=='a4bb9a5bcce3346fd77e5d8ec1476cd60ae2978c73a70deeedf4f5dfb2b06835'
summary={'manifest_entries_verified':len(manifest['files']),'delta_rows_verified':len(delta['rows']),'changed_paths_verified':len(changed),'A_B_exact_pairs':338,'UPLC_exact_baseline':169,'map_positions_verified':len(position_maps),'changed_map_field_classes':dict(fields),'changed_occurrences_unique_candidates':len(occurrences),'name_changes':[{'old':k[0],'new':k[1],'count':v} for k,v in names.items() if k[0]!=k[1]],'tracked_bytes_old':sum(x['old_bytes'] for x in delta['rows'] if x['changed']),'tracked_bytes_new':sum(x['new_bytes'] for x in delta['rows'] if x['changed'])}
(out/'verification.json').write_text(json.dumps(summary,indent=2)+'\n');(out/'occurrence-deltas.json').write_text(json.dumps(occurrences,indent=2)+'\n');print(json.dumps(summary,indent=2))
