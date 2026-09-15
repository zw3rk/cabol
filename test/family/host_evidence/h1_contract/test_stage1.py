import copy, sys, unittest
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from schema import strict_contract
from stage1 import load_authority, make_honest_certificate, check_stage1

class Stage1Red(unittest.TestCase):
    def test_generic_data_record_is_not_a_stage1_certificate(self):
        value={"schema":"host-evidence-h1-contract-v1","authority_ref":"a"*64,"toolchain_ref":"b"*64,
               **{name:[] for name in __import__('schema').TABLES}}
        value["physical_sources"]=[{"id":"c"*64,"kind":"physical","data":{"repo_path":"fixture.ml"}}]
        with self.assertRaises(ValueError): strict_contract(value)

    def test_source_positive_and_one_fact_negative(self):
        authority=load_authority(); positive=make_honest_certificate(authority)
        strict_contract(positive)
        self.assertEqual(check_stage1(authority, positive).selected_subject, "direct")
        negative=copy.deepcopy(positive); negative["physical_sources"][0]["sha256"]="0"*64
        strict_contract(negative)
        result=check_stage1(authority, negative)
        self.assertEqual((result.phase,result.code,result.selected_subject), ("semantic","SOURCE_FACT_MISMATCH","direct"))

if __name__ == '__main__': unittest.main()
