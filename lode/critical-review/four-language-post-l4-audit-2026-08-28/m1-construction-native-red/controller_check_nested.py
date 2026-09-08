from pathlib import Path
import importlib.util,json,re,hashlib
OUT=Path(__file__).resolve().parent
spec=importlib.util.spec_from_file_location('decoder','/Users/angerman/Projects/zw3rk/cabol/scripts/check_golden_sourcemap_candidates.py')
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
records=[]
for case in ['original','terminal-loop','nested-if']:
 source=(OUT/(case+'.cabol')).read_text();lines=source.splitlines()
 expected=[(i,line.index('MOVE')) for name in ['COUNTER','TOTAL'] for i,line in enumerate(lines) if re.fullmatch(r'\s*MOVE 0 TO '+name+r'\.?',line)]
 assert len(expected)==2
 data=[]
 for version in ['6cd','c57']:
  p=OUT/'nested-native'/version/(case+'.uplc');raw=p.read_text();maps=m.decode_mappings(m.load_strict_json(Path(str(p)+'.map')))
  matches=list(re.finditer(r'\(lam (loop_\w+) \[\1 (?P<first>\(con integer 0\)) (?P<second>\(con integer 0\))\]\)',raw));assert len(matches)==1
  match=matches[0];actual=[];indices=[]
  for name in ['first','second']:
   offset=match.start(name);line=raw[:offset].count('\n');col=offset-(raw.rfind('\n',0,offset)+1)
   entries=[(i,t) for i,t in enumerate(maps) if t[:2]==(line,col)];assert len(entries)==1
   i,t=entries[0];assert t[2]==str(OUT/(case+'.cabol')) and t[5]=='0';actual.append(t[3:5]);indices.append(i)
  pairs=[{'expected':e,'actual':a,'correct':a==e,'wrong_other_owner_rejected':a!=expected[1-i]} for i,(e,a) in enumerate(zip(expected,actual))]
  data.append({'version':version,'segment_indices':indices,'loop_binding':match.group(1),'pairs':pairs,'uplc_sha256':hashlib.sha256(p.read_bytes()).hexdigest()})
 assert data[0]['uplc_sha256']==data[1]['uplc_sha256']
 assert all(x['correct'] for x in data[0]['pairs'])
 expected_flags={'original':[True,True],'terminal-loop':[False,False],'nested-if':[False,True]}[case]
 assert [x['correct'] for x in data[1]['pairs']]==expected_flags
 records.append({'case':case,'exact_uplc_equal':True,'runs':data})
result={'status':'NATIVE_RED_CHARACTERIZED','compiler_calls':6,'compiler_exit_codes':[0]*6,'three_upcl_pairs_equal':True,'c57_wrong_initializer_occurrences':3,'cases':records,'scope':'O1 compact only; actual unique loop lambda and ordered initializer operands, not all equal-valued constants. No source edit or build.'}
(OUT/'controller-nested-ownership-results.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(result,indent=2))
