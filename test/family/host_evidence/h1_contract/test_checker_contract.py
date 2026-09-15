import unittest, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from checker_contract import *
class CheckerMeta(unittest.TestCase):
    def test_accept_all_and_reject_all_fail_protocol(self):
        cases=[{"positive":True,"candidate":{},"selection":"x"},
               {"positive":False,"code":"WRONG_REFERENCE_TARGET","candidate":{},"selection":"x"}]
        with self.assertRaises(AssertionError): run_checker_contract(lambda *_: Accepted("x"),None,None,cases)
        with self.assertRaises(AssertionError): run_checker_contract(lambda *_: Rejected("semantic","x","x","x"),None,None,cases)
if __name__ == '__main__': unittest.main()
