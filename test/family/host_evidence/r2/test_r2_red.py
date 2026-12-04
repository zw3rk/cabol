"""H1 R2 red matrix: these assertions intentionally fail at 5d930a6."""
from __future__ import annotations
import copy,json,subprocess,tempfile,unittest
from pathlib import Path
HERE=Path(__file__).resolve().parents[4]
PRODUCER=HERE/'_build/default/scripts/host_evidence/host_evidence_main.exe'
FIXTURE=HERE/'test/family/host_evidence/syntax/applications_and_metadata.ml'
import sys;sys.path.insert(0,str(HERE/'scripts/host_evidence'))
from contract import load_strict_json,strict_bundle,canonical

def fresh():
 with tempfile.TemporaryDirectory() as td:
  q=Path(td)/'x.json'; rel=str(FIXTURE.relative_to(HERE))
  x=subprocess.run([str(PRODUCER),'generate',str(HERE),str(q),rel],capture_output=True,text=True,timeout=30)
  if x.returncode:raise RuntimeError(x.stderr)
  return load_strict_json(str(q))
def public_reject(v):
 with tempfile.TemporaryDirectory() as td:
  q=Path(td)/'x.json';q.write_bytes(canonical(v));rel=str(FIXTURE.relative_to(HERE))
  x=subprocess.run([str(PRODUCER),'check',str(HERE),str(q),rel],capture_output=True,text=True,timeout=30)
  return x.returncode != 0
class R2Red(unittest.TestCase):
 def assert_both(self,mut):
  v=fresh();mut(v)
  with self.assertRaises(ValueError):strict_bundle(v)
  self.assertTrue(public_reject(v))
 def test_unknown_root(self):self.assert_both(lambda v:v.update(complete=True))
 def test_unknown_environment(self):self.assert_both(lambda v:v['hosts'][0]['applications'][0].update(environment={'complete':True}))
 def test_missing_environment(self):
  def m(v):v['hosts'][0]['applications'][0].pop('environment',None)
  self.assert_both(m)
 def test_missing_declared_type(self):
  def m(v):
   if v['hosts'][0]['declarations']:v['hosts'][0]['declarations'][0].pop('declared_type',None)
  self.assert_both(m)
 def test_bad_obligation_kind(self):self.assert_both(lambda v:v['hosts'][0]['obligations'][0].update(kind='invented'))
 def test_missing_needs_value_references(self):
  def m(v):
   app=v['hosts'][0]['applications'][0]
   app['callee_resolution']={'kind':'needs_value','expression':copy.deepcopy(app['callee'])}
  self.assert_both(m)
 def test_orphan_application_node(self):
  def m(v):v['hosts'][0]['applications'][0]['node']['path']=[{'kind':'field','name':'absent'}]
  self.assert_both(m)
 def test_out_of_bounds_argument(self):
  def m(v):v['hosts'][0]['applications'][0]['arguments'][0]['expression']['span']['end_byte']=10**9
  self.assert_both(m)
 def test_duplicate_child(self):
  def m(v):
   n=v['hosts'][0]['nodes'];n[0]['children'].append(copy.deepcopy(n[0]['children'][0]))
  self.assert_both(m)
 def test_nonhex_ids(self):
  def m(v):v['hosts'][0]['applications'][0]['node']['host']='nothex'
  self.assert_both(m)

 def test_unknown_host_schema(self):
  def m(v):v['hosts'][0]['schema']='invented-host-schema'
  self.assert_both(m)
 def test_duplicate_host(self):
  def m(v):v['hosts'].append(copy.deepcopy(v['hosts'][0]))
  self.assert_both(m)
 def test_bad_declared_type_reference(self):
  def m(v):
   declarations=v['hosts'][0]['declarations']
   if declarations:
    declared=copy.deepcopy(v['hosts'][0]['nodes'][0]['node'])
    declared['constructor']='forged'
    declarations[0]['declared_type']=declared
  self.assert_both(m)

 def test_phony_host_target_cannot_be_shadowed(self):
  shadow=HERE/'host-evidence-build'
  try:
   shadow.touch()
   result=subprocess.run(['make','-n','host-evidence-build'],cwd=HERE,
                         capture_output=True,text=True,timeout=10)
   self.assertEqual(result.returncode,0,result.stderr)
   self.assertIn('dune build',result.stdout)
  finally:
   shadow.unlink(missing_ok=True)

if __name__ == '__main__': unittest.main()
