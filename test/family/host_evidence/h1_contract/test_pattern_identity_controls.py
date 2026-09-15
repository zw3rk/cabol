"""Pattern bindings require compiler identities, including special binders."""
from pathlib import Path
import tempfile
import unittest

from source_oracle import HERE
from stage2_controls import compile_probe, observe_source, selected_typed_use


class PatternIdentityControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-pattern-identities-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.probe = compile_probe(cls.scratch)

    def test_effect_continuation_has_a_real_compiler_binding(self):
        observed = observe_source(self.probe, HERE.parent / "syntax/pattern_matrix.ml", self.scratch)
        use = selected_typed_use(observed, "structure/16/binding/0/rhs/body/case/0/rhs/argument/0",
                                 "Pexp_ident", "continuation", "Texp_ident")
        self.assertEqual(use["binding_occurrences"], [{"namespace": "value", "name": "continuation",
            "source": "pattern_matrix.ml", "span": [987, 999, False]}])

    def test_unpack_module_use_has_its_module_binding_identity(self):
        observed = observe_source(self.probe, HERE / "syntax/pattern_unpack_use.ml", self.scratch)
        use = selected_typed_use(observed, "structure/1/binding/0/rhs/body/expression/module",
                                 "Pmod_ident", "M", "Tmod_ident")
        self.assertEqual(use["binding_occurrences"], [{"namespace": "module", "name": "M",
            "source": "pattern_unpack_use.ml", "span": [64, 65, False]}])

    def test_or_arms_retain_two_occurrences_of_one_compiler_identity(self):
        observed = observe_source(self.probe, HERE / "syntax/pattern_additions.ml", self.scratch)
        use = selected_typed_use(observed, "structure/7/binding/0/rhs/case/0/rhs", "Pexp_ident", "n", "Texp_ident")
        self.assertEqual(use["binding_occurrences"], [
            {"namespace": "value", "name": "n", "source": "pattern_additions.ml", "span": [382, 383, False]},
            {"namespace": "value", "name": "n", "source": "pattern_additions.ml", "span": [391, 392, False]},
        ])


if __name__ == "__main__":
    unittest.main()
