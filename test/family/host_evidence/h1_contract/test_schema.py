import copy, hashlib, sys, unittest
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
sys.path.insert(0, str(Path(__file__).parents[1] / "r9"))
from schema import strict_contract
from mutations import mutate_fact, assert_one_fact_change
from test_r9_contracts import dune_certificate

def envelope():
    return {"schema":"host-evidence-h1-contract-v1", "authority_ref":"a"*64, "toolchain_ref":"b"*64,
            **{name: [] for name in __import__('schema').TABLES}}
class SchemaContract(unittest.TestCase):
    def test_strict_envelope_and_one_fact_mutations(self):
        value=envelope(); value["physical_sources"]=[{"id":"c"*64,"kind":"physical","data":{"repo_path":"x.ml"}}]
        strict_contract(value); changed=copy.deepcopy(value); changed["physical_sources"][0]["data"]["repo_path"]="y.ml"; strict_contract(changed)
    def test_rejects_unknown_null_wrong_type(self):
        value=envelope()
        for change in (lambda x:x.update(extra=True), lambda x:x.update(authority_ref=None), lambda x:x.update(nodes={})):
            candidate=copy.deepcopy(value); change(candidate)
            with self.assertRaises(ValueError): strict_contract(candidate)
if __name__ == '__main__': unittest.main()
