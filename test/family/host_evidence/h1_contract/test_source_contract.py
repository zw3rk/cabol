import json, subprocess, tempfile, unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[4]
PRODUCER=ROOT/'_build/default/scripts/host_evidence/host_evidence_main.exe'
FIX=Path(__file__).parent/'syntax'
from source_oracle import load_authority, prepare_controls, check_source
class SourceContract(unittest.TestCase):
    def test_new_fixtures_pass_pinned_compiler_control(self):
        ocamlc=subprocess.run(['which','ocamlc'],capture_output=True,text=True,check=True).stdout.strip()
        for source in sorted(FIX.glob('*.ml')):
            result=subprocess.run([ocamlc,'-stop-after','typing',str(source)],capture_output=True,text=True,timeout=10)
            self.assertEqual(result.returncode,0,result.stderr)
    def test_application_vectors_are_source_addressed(self):
        relative='test/family/host_evidence/h1_contract/syntax/application_cases.ml'
        with tempfile.TemporaryDirectory() as directory:
            report=Path(directory)/'report.json'
            subprocess.run([str(PRODUCER),'generate',str(ROOT),str(report),relative],check=True)
            host=json.loads(report.read_text())['hosts'][0]
            vectors={(a['node']['path'].__str__(),tuple((x['position'],x['label']) for x in a['arguments'])) for a in host['applications']}
            self.assertIn(((0,''),(1,'')),{v for _,v in vectors})
            self.assertIn(((0,'~right'),(1,'~left'),(2,'')),{v for _,v in vectors})
            self.assertIn(((0,'?flag'),(1,'')),{v for _,v in vectors})
            self.assertIn(((0,'~flag'),(1,'')),{v for _,v in vectors})
    def test_source_oracle_uses_pinned_authority_and_rejects_wrong_fact(self):
        authority=load_authority(ROOT, "pin", Path(__file__).parent/'fixtures.json')
        observations=prepare_controls(authority, Path(tempfile.mkdtemp()))
        good=check_source(authority, observations, {"source":"direct","sha256":observations["direct"]["sha256"]}, "direct")
        self.assertEqual(good.selected_subject, "direct")
        bad=check_source(authority, observations, {"source":"first","sha256":"0"*64}, "direct")
        self.assertEqual((bad.phase,bad.code), ("semantic","SOURCE_FACT_MISMATCH"))
if __name__=='__main__': unittest.main()
