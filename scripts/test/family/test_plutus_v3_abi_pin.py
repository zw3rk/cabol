from __future__ import annotations

import importlib.util
from pathlib import Path
import unittest


SCRIPT = Path(__file__).with_name("check_plutus_v3_abi_pin.py")
SPEC = importlib.util.spec_from_file_location("check_plutus_v3_abi_pin", SCRIPT)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError(f"cannot load {SCRIPT}")
abi_pin = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(abi_pin)


class PlutusV3AbiPinTest(unittest.TestCase):
    def test_extracts_ocaml_integer_constants_by_module(self) -> None:
        source = """
        module A = struct
          let tag = 0
          module B = struct
            let field = 3
          end
        end
        """
        self.assertEqual(
            abi_pin.extract_constants(source),
            {"A.tag": 0, "A.B.field": 3},
        )

    def test_pin_rejects_a_wrong_checked_constant(self) -> None:
        expected = {"layout_constants": {"ScriptContext.constr_tag": 0}}
        errors = abi_pin.validate_constants(
            expected, {"ScriptContext.constr_tag": 1}
        )
        self.assertEqual(
            errors,
            ["ScriptContext.constr_tag: pinned 0, implementation 1"],
        )


if __name__ == "__main__":
    unittest.main()
