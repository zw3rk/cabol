import copy, sys, unittest
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from schema import strict_contract

class Stage1Red(unittest.TestCase):
    def test_generic_data_record_is_not_a_stage1_certificate(self):
        value={"schema":"host-evidence-h1-contract-v1","authority_ref":"a"*64,"toolchain_ref":"b"*64,
               **{name:[] for name in __import__('schema').TABLES}}
        value["physical_sources"]=[{"id":"c"*64,"kind":"physical","data":{"repo_path":"fixture.ml"}}]
        with self.assertRaises(ValueError): strict_contract(value)

if __name__ == '__main__': unittest.main()
