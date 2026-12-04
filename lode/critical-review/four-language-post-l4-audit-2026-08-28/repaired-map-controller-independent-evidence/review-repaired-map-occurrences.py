from pathlib import Path
import collections,hashlib,json,re
P=Path('/private/tmp/cabol-completion-20260908/repaired-integrated-publication-proposal')
R=P/'generation-a/tree'
BASE=Path('/Users/angerman/Projects/zw3rk/cabol')
OUT=P.parent/'repaired-map-controller-independent-evidence'
B64={c:i for i,c in enumerate('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/')}
def decode(doc):
 src=ln=col=name=0;out=[]
 for gen_line,line in enumerate(doc['mappings'].split(';')):
  gen_col=0
  for enc in line.split(','):
   if not enc:continue
   values=[];n=shift=0
   for c in enc:
    v=B64[c];n|=(v&31)<<shift
    if v&32:shift+=5
    else:values.append(-(n>>1) if n&1 else n>>1);n=shift=0
   assert shift==0 and len(values) in (1,4,5)
   gen_col+=values[0]
   if len(values)==1:out.append((gen_line,gen_col,None,None,None,None));continue
   src+=values[1];ln+=values[2];col+=values[3]
   actual_name=None
   if len(values)==5:name+=values[4];actual_name=doc['names'][name]
   out.append((gen_line,gen_col,doc['sources'][src],ln,col,actual_name))
 return out
cases={}
for row in json.loads((P/'plan.json').read_text())['rows']:
 if row['scope']!='golden':continue
 fixture=Path(row['source']).stem
 layout='pretty' if '--pretty' in row['argv_after_executable'] else 'compact'
 sides=[]
 for root in [BASE,R]:
  b=(root/row['output']).read_bytes()
  doc=json.loads((root/(row['output']+'.map')).read_bytes())
  sides.append((b,decode(doc),doc))
 cases[fixture+'-O1-'+layout]=sides
selected=[];mutations=[]
def find_occ(case,pattern,group=1):
 b,segments,_=cases[case][1];s=b.decode();out=[]
 for m in re.finditer(pattern,s):
  index=m.start(group);prefix=s[:index];pos=(prefix.count('\n'),len(prefix.rsplit('\n',1)[-1]))
  matches=[(n,t) for n,t in enumerate(segments) if t[:2]==pos]
  assert len(matches)==1,(case,pos,matches)
  n,t=matches[0];old=cases[case][0][1][n]
  out.append((n,t,old,s[index:index+70]))
 return out

def check(case,pattern,expected,source_text,control,negative=None):
 found=find_occ(case,pattern);assert found,(case,pattern)
 for n,t,old,suffix in found:
  assert t[3:]==expected,(case,control,t,expected)
  physical=(R/t[2]).read_text().splitlines()[t[3]];assert re.search(re.escape(source_text).replace(r'\ ',r'\s+'),physical),(case,t,physical)
  selected.append({'case':case,'control':control,'segment':n,'generated':t[:2],'emitted_suffix':suffix,'old':old[2:],'repaired':t[2:],'physical_source':physical})
  if negative:
   bad=(*t[:3],*negative);assert bad[3:]!=expected
   mutations.append({'case':case,'control':control,'mutation':'wrong source tuple','rejected':True,'candidate':bad[2:]})
 return found

for level in [1]:
 for layout in ['compact','pretty']:
  for fixture,value,move,use,decl,name in [('array_assign_test',42,31,32,14,'EXPECTED'),('array_assign_dynamic_test',99,33,34,15,'WS-EXPECTED')]:
   case=f'{fixture}-O{level}-{layout}'
   a=check(case,rf'\[\(builtin iData\) (\(con integer {value}\))',(move,11,str(value)),f'MOVE {value} TO','array MOVE producer',(decl,10,name))
   usecol=38 if value==42 else 43
   bs=check(case,rf'\[\(builtin equalsInteger\) [^\[\]\n]*? (\(con integer {value}\))',(use,usecol,str(value)),name,'distinct comparison use',(move,11,str(value)))
   x,y=a[0][1],bs[0][1]
   assert collections.Counter([x[2:],y[2:]])==collections.Counter([y[2:],x[2:]])
   assert y[3:]!=(move,11,str(value)) and x[3:]!=(use,usecol,str(value))
   mutations.append({'case':case,'control':'array producer/comparison ownership','mutation':'swap equal-value source tuples, provenance multiset unchanged','rejected':True})
  for fixture,values,wrongline,wrongcol in [('inspect_all_test',[(5,35),(11,33)],38,14),('search_all_test',[(20,35),(10,33),(5,32)],37,20),('search_test',[(17,34),(11,32),(7,31)],36,20)]:
   case=f'{fixture}-O{level}-{layout}'
   for value,move in values:check(case,rf'\[\(builtin iData\) (\(con integer {value}\))',(move,11,str(value)),f'MOVE {value} TO','array MOVE versus later condition',(wrongline,wrongcol,str(value)))
  case=f'size_error_test-O{level}-{layout}'
  for prefix in ['v3_md_tag','v3_txinfo_tag','v3_ctx_tag']:
   check(case,rf'\[\(builtin equalsInteger\) {prefix}_[0-9]+ (\(con integer 0\))',(29,7,'0'),'MAIN.','protocol zero versus WS declaration',(15,10,'WS-OVERFLOW-FLAG'))
  case=f'test_replace_directive-O{level}-{layout}'
  check(case,r'\[\(builtin equalsInteger\) (\(con integer 12345\)) \(con integer 12345\)',(35,14,'12345'),'IF WS-TEST-VALUE = 12345','comparison retained WS use',(32,7,'12345'))
  check(case,r'\[\(builtin equalsInteger\) \(con integer 12345\) (\(con integer 12345\))',(35,30,'12345'),'IF WS-TEST-VALUE = 12345','comparison authored RHS',(32,7,'12345'))
# Independent retained variable declaration and preamble-use controls at exact emitted occurrences.
for layout in ['compact','pretty']:
 case=f'always_accept-O1-{layout}'
 check(case,r'\(lam (CONTRACT_TRANSACTION_[0-9]+)',(12,10,'CONTRACT_TRANSACTION'),'05 CONTRACT-TRANSACTION.','variable declaration precedence',(22,7,'CONTRACT_TRANSACTION'))
 check(case,r'\[\(builtin unConstrData\) (CONTRACT_TRANSACTION_[0-9]+)',(22,7,'CONTRACT_TRANSACTION'),'MAIN-LOGIC.','variable preamble use',(12,10,'CONTRACT_TRANSACTION'))
 check(case,r'\[\(builtin unConstrData\) (SCRIPT_INFO_[0-9]+)',(22,7,'SCRIPT_INFO'),'MAIN-LOGIC.','SCRIPT_INFO preamble use',(17,10,'SCRIPT_INFO'))
result={'actual_integrated_source':'16ead07a250f02c64a6570ae4c6bca1e3d1c1675','patch_sha256':hashlib.sha256((P/'PROPOSED-REPAIRED-PUBLICATION-MAPS.patch').read_bytes()).hexdigest(),'positive_occurrences':len(selected),'negative_wrong_owner_controls':len(mutations),'scope':'Original R1-R4 plus declaration/use invariants on actual default-config compact/pretty proposal files; uses independent prior source-derived assertions, no compiler execution.'}
(OUT/'source-aware-controls.json').write_text(json.dumps(selected,indent=2)+'\n')
(OUT/'mutation-controls.json').write_text(json.dumps(mutations,indent=2)+'\n')
(OUT/'source-aware-results.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(result,indent=2))
