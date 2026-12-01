#!/usr/bin/env python3
"""Quoted Dune names must retain protected registration collision checks."""

from pathlib import Path
import unittest

import test_dune_registration_inventory as inventory


FORMS = (("test", "name"), ("tests", "names"),
         ("executable", "name"), ("executables", "names"))
PROTECTED = sorted(name for label in inventory.EXPECTED.values()
                   if label.split()[0] in ("test", "tests", "executable")
                   for name in label.split()[2:])


def append_registration(source, kind, field, name):
    return source + f"\n({kind} ({field} {name}) (libraries ounit2))\n"


class RegistrationQuotedNamesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source = Path(__file__).with_name("dune").read_text()

    def test_quoted_unrelated_names_are_accepted(self):
        for kind, field in FORMS:
            with self.subTest(kind=kind):
                self.assertEqual(inventory.inventory_errors(append_registration(
                    self.source, kind, field, '"future_quoted_registration"')), [])

    def test_all_quoted_protected_names_collide_in_all_forms(self):
        # Lane 99 r32 B3: 68 (was 69; the test_m31_surface_split_census pin
        # went with r19 a49182fa2's authorized older-route deletion).
        self.assertEqual(len(PROTECTED), 68)
        # Speedup: parse the shared baseline once; each candidate is the
        # baseline stanza list plus one tiny addition stanza. List concat
        # is exactly equal to stanzas(source + addition) (verified), so the
        # same assertions run without re-tokenizing 42KB per candidate.
        baseline = inventory.stanzas(self.source)
        accepted = []
        for kind, field in FORMS:
            for name in PROTECTED:
                extra = inventory.stanzas(
                    f'({kind} ({field} "{name}") (libraries ounit2))')
                if not inventory.inventory_errors_for_stanzas(baseline + extra):
                    accepted.append((kind, name))
        self.assertEqual(accepted, [])

    def test_mixed_plural_names_still_detect_protected_collision(self):
        for kind, field in FORMS[1::2]:
            with self.subTest(kind=kind):
                source = append_registration(self.source, kind, field,
                    '"future_one" "test_va_value_predicates" future_two')
                self.assertTrue(any("test_va_value_predicates" in e
                                    for e in inventory.inventory_errors(source)))

    def test_escaped_names_preserve_positive_and_negative_values(self):
        # Dune 3.18.2 lexer: decimal/hex byte escapes and LF/CRLF continuation.
        variants = (lambda s: '"\\116' + s[1:] + '"',
                    lambda s: '"\\x74' + s[1:] + '"',
                    lambda s: '"' + s[:4] + "\\\n \t" + s[4:] + '"',
                    lambda s: '"' + s[:4] + "\\\r\n\t " + s[4:] + '"')
        baseline = inventory.stanzas(self.source)
        for index, encode in enumerate(variants):
            with self.subTest(encoding=index):
                probe = inventory.stanzas(
                    f'(test (name {encode("test_future_name")}) (libraries ounit2))')
                self.assertEqual(
                    inventory.inventory_errors_for_stanzas(baseline + probe), [])
                accepted = []
                for name in PROTECTED:
                    extra = inventory.stanzas(
                        f'(test (name {encode(name)}) (libraries ounit2))')
                    if not inventory.inventory_errors_for_stanzas(baseline + extra):
                        accepted.append(name)
                self.assertEqual(accepted, [])

    def test_dune_escape_values_are_not_json_escape_values(self):
        cases = ((r'"a\039b"', "a'b"), (r'"a\x5Fb"', "a_b"),
                 (r'"a\'b"', "a'b"), (r'"a\"b"', 'a"b'),
                 (r'"a\\b"', "a\\b"), (r'"a\%{b}"', "a%{b}"),
                 (r'"a\nb\rc\td\be"', "a\nb\rc\td\be"),
                 (r'"a\255b"', "a\xffb"), (r'"a\xFFb"', "a\xffb"),
                 (r'a\116b', r'a\116b'))
        for raw, value in cases:
            with self.subTest(raw=raw):
                self.assertEqual(inventory.name_value(raw), value)

    def test_unsupported_name_forms_fail_closed(self):
        forms = (r'"test_\u0076a_value_predicates"', r'"test_\12"',
                 r'"test_\256"', r'"test_\xG0"', r'"test_\x7"',
                 r'"test_\q"', '"%{dynamic_name}"', '%{dynamic_name}',
                 '(nested_name)', r'"\| block_name"', r'"\> raw_name"')
        for name in forms:
            with self.subTest(name=name):
                self.assertTrue(inventory.inventory_errors(append_registration(
                    self.source, "test", "name", name)))

    def test_name_decoding_does_not_change_stanza_tokens_or_hashes(self):
        source = append_registration("", "test", "name", r'"\116est_future"')
        stanza = inventory.stanzas(source)[0]
        before = inventory.digest(stanza)
        self.assertIn(r'"\116est_future"', stanza)
        inventory.inventory_errors(self.source + source)
        self.assertEqual(inventory.digest(stanza), before)
        self.assertIn(r'"\116est_future"', inventory.stanzas(source)[0])

    def test_exhaustive_protected_deletions_and_exact_duplicates(self):
        stanzas = [s for s in inventory.stanzas(self.source)
                   if inventory.digest(s) in inventory.EXPECTED]
        # Lane 99 r32 B3: 75 (was 76; see the test_m31_surface_split_census
        # note above).
        self.assertEqual(len(stanzas), 75)
        baseline = inventory.stanzas(self.source)
        for index, stanza in enumerate(stanzas):
            with self.subTest(stanza=index):
                kept = [s for i, s in enumerate(stanzas) if i != index]
                self.assertTrue(inventory.inventory_errors_for_stanzas(kept))
                self.assertTrue(
                    inventory.inventory_errors_for_stanzas(baseline + [stanza]))

    def test_exhaustive_changed_bare_duplicates(self):
        baseline = inventory.stanzas(self.source)
        accepted = []
        for name in PROTECTED:
            extra = inventory.stanzas(f'(test (name {name}) (libraries ounit2))')
            if not inventory.inventory_errors_for_stanzas(baseline + extra):
                accepted.append(name)
        self.assertEqual(accepted, [])

    def test_dependency_action_and_helper_mutations_remain_rejected(self):
        stanzas = [s for s in inventory.stanzas(self.source)
                   if inventory.digest(s) in inventory.EXPECTED]
        mutations = []
        for index, stanza in enumerate(stanzas):
            for field in ("deps", "action", "target", "targets"):
                if field not in stanza:
                    continue
                changed = list(stanza)
                at = changed.index(field) + 1
                while changed[at] == "(":
                    at += 1
                changed[at] += "_changed"
                candidate = list(stanzas)
                candidate[index] = tuple(changed)
                mutations.append((index, field, candidate))
        self.assertGreater(len(mutations), 76)
        accepted = [(i, field) for i, field, candidate in mutations
                    if not inventory.inventory_errors_for_stanzas(candidate)]
        self.assertEqual(accepted, [])


if __name__ == "__main__":
    unittest.main(verbosity=2)
