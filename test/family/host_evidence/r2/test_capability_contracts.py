from __future__ import annotations
import copy,json,subprocess,tempfile,unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[4]
PRODUCER=ROOT/'_build/default/scripts/host_evidence/host_evidence_main.exe'
SYNTAX=ROOT/'test/family/host_evidence/syntax'
import sys;sys.path.insert(0,str(ROOT/'scripts/host_evidence'))
from contract import load_strict_json,strict_bundle,canonical

CAPABILITY_CONTRACTS={
 'applications':('applications_and_metadata.ml',{'Pexp_apply','Pexp_field'}),
 'partial_application':('partial_application.ml',{'Pexp_apply','Pexp_function'}),
 'objects':('object_expression.ml',{'Pexp_object','Pcl_structure'}),
 'classes':('classes_objects.ml',{'Pexp_object','Pcl_structure','Pcty_signature'}),
 'modules':('modules_and_signatures.ml',{'Pmod_structure','Pmod_functor','Pmod_apply'}),
 'patterns':('pattern_matrix.ml',{'Ppat_tuple','Ppat_record','Ppat_construct','Ppat_alias','Ppat_or'}),
 'interfaces':('nested_interface.mli',{'Psig_module','Psig_value'}),
}
class CapabilityContracts(unittest.TestCase):
 def emit(self,name):
  with tempfile.TemporaryDirectory() as td:
   report=Path(td)/'bundle.json';rel=str((SYNTAX/name).relative_to(ROOT));r=subprocess.run([str(PRODUCER),'generate',str(ROOT),str(report),rel],capture_output=True,text=True,timeout=30);self.assertEqual(r.returncode,0,r.stderr);return load_strict_json(str(report))
 def test_exact_positive_contracts(self):
  for capability,(name,constructors) in CAPABILITY_CONTRACTS.items():
   with self.subTest(capability=capability):
    host=self.emit(name)['hosts'][0];actual={x['node']['constructor'] for x in host['nodes']};self.assertTrue(constructors<=actual,(capability,constructors-actual))
 def test_partial_application_is_retained(self):
  apps=self.emit('partial_application.ml')['hosts'][0]['applications'];self.assertTrue(any(len(a['arguments'])==1 for a in apps))
 def test_object_expression_is_actual_compiler_control(self):
  host=self.emit('object_expression.ml')['hosts'][0];actual={x['node']['constructor'] for x in host['nodes']};self.assertIn('Pexp_object',actual);self.assertIn('Pcl_structure',actual)
 def test_negative_application_deletion_is_executable(self):
  value=self.emit('applications_and_metadata.ml');host=value['hosts'][0];self.assertTrue(host['applications']);host['applications']=[]
  with tempfile.TemporaryDirectory() as td:
   report=Path(td)/'bundle.json';report.write_bytes(canonical(value));rel='test/family/host_evidence/syntax/applications_and_metadata.ml';r=subprocess.run([str(PRODUCER),'check',str(ROOT),str(report),rel],capture_output=True,text=True,timeout=30);self.assertNotEqual(r.returncode,0)
if __name__=='__main__':unittest.main()
