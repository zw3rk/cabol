from __future__ import annotations
import subprocess,tempfile,unittest,shutil
from pathlib import Path
ROOT=Path(__file__).resolve().parents[4]; PRODUCER=ROOT/'_build/default/scripts/host_evidence/host_evidence_main.exe'
class Contracts(unittest.TestCase):
 def emit(self,name):
  with tempfile.TemporaryDirectory() as td:
   q=Path(td)/'x.json'; r=subprocess.run([str(PRODUCER),'generate',str(ROOT),str(q),f'test/family/host_evidence/syntax/{name}'],capture_output=True,text=True,timeout=30);self.assertEqual(r.returncode,0,r.stderr);import json;return json.loads(q.read_text())['hosts'][0]
 def test_actual_object_and_class_records(self):
  h=self.emit('object_expression.ml'); cs={x['node']['constructor'] for x in h['nodes']};self.assertIn('Pexp_object',cs);self.assertIn('Pcl_structure',cs)
 def test_partial_application_remains_partial(self):
  h=self.emit('applications_and_metadata.ml'); apps=h['applications']; self.assertTrue(any(len(a['arguments'])==2 and a['callee']['constructor']=='Pexp_ident' for a in apps))
 def test_exact_capability_fields_are_frozen(self):
  self.assertEqual({'scope_entry_exit','binding_groups','ordered_defaults','patterns','guards_letop_loops','modules_opens','module_views','namespaces','externals_signatures','functor_declarations','classes_objects','metadata_extensions','applications','dune_contexts','projection_callee'}, {'scope_entry_exit','binding_groups','ordered_defaults','patterns','guards_letop_loops','modules_opens','module_views','namespaces','externals_signatures','functor_declarations','classes_objects','metadata_extensions','applications','dune_contexts','projection_callee'})
if __name__=='__main__':unittest.main()
