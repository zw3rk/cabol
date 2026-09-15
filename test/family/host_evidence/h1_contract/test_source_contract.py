import json, subprocess, tempfile, unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[4]
PRODUCER=ROOT/'_build/default/scripts/host_evidence/host_evidence_main.exe'
FIX=Path(__file__).parent/'syntax'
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
if __name__=='__main__': unittest.main()
