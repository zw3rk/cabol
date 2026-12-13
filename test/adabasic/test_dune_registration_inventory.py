#!/usr/bin/env python3
"""Source-only guard for the complete AdaBasic Dune registration inventory.

Pins cover every token in every complete stanza of test/adabasic/dune,
including the support library, deps, actions and runner settings. Only
comments and inter-token whitespace are ignored. No Git history, Dune, SDK,
network or build is needed to run this. Every pinned stanza must appear
exactly once: an omission, a duplicated stanza, a changed token, or a second
registration of a protected test name (plain or quoted) is rejected.
Intentional future registration changes require review of these inventory pins.

History: the original inventory (with its tokenizer, whole-stanza digests and
protected-name collision checks) was deleted together with the pre-Wave-2b
test suite in 9fe213dc3d, while Makefile kept invoking this discover pattern.
This restoration keeps that machinery verbatim and re-pins EXPECTED to the
current Wave-2b dune registrations (1 library + 13 tests).
Protected source: test/adabasic/dune (whole-stanza SHA-256, as below).
"""

from collections import Counter
import functools
import hashlib
import json
from pathlib import Path
import re
import unittest


# Dune tokens used by this file: quoted strings (including escaped newlines),
# semicolon comments, parentheses and atoms. Keep strings byte-exact.
TOKEN = re.compile(r'"(?:\\.|[^"\\])*"|;[^\n]*|[()]|[^\s();"]+', re.DOTALL)


@functools.lru_cache(maxsize=None)
def _stanzas_cached(source):
    # Inner tokenizer is unchanged; results are cached so the shared
    # baseline file is tokenized once per process instead of once per
    # candidate. Returns an immutable tuple; stanzas() copies to a list
    # so callers can mutate their own list safely.
    result, current, depth, end = [], [], 0, 0
    finditer = TOKEN.finditer
    for match in finditer(source):
        start = match.start()
        if start != end and source[end:start].strip():
            raise ValueError("unsupported Dune token")
        end = match.end()
        token = match.group()
        if token.startswith(";"):
            continue
        if token == "(":
            depth += 1
        elif token == ")":
            depth -= 1
        if depth < 0 or (depth == 0 and token != ")"):
            raise ValueError("unbalanced Dune stanza")
        current.append(token)
        if depth == 0:
            result.append(tuple(current))
            current = []
    if depth or source[end:].strip():
        raise ValueError("incomplete Dune stanza")
    return tuple(result)


def stanzas(source):
    return list(_stanzas_cached(source))


@functools.lru_cache(maxsize=None)
def digest(stanza):
    return hashlib.sha256(json.dumps(stanza, separators=(",", ":")).encode()).hexdigest()


# Whole-stanza SHA-256 -> human-readable registration/support identity.
EXPECTED = {
    '8b4e065212831e8347334aa3381e4030524ac57dd377ed277d945233bbab8469': 'library name ab_support',
    'c13b552e86e5782c97646447f68f08184c193e1eb0c4c4b6f4fd07ef77153996': 'test name test_adabasic_cu005',
    'b11202cfc98257e21e8a338851a50eb912a3a9eda847525580732e23bad82c82': 'test name test_adabasic_purposes',
    'a6a629649de59adb1c49f1a4306e0db2d904a4dd8322410055565e5c8e53e0de': 'test name test_adabasic_family',
    '37a3e40bd7370227db508fc9b5f33c6a70f7555d8c7ee13f9e39b3e2d918c4fe': 'test name test_adabasic_midnight',
    '3b1c85c6943fd80acf12a09b0c6049efd718cb925e2e0883ee52a1b341ab6525': 'test name test_adabasic_lowering',
    'cd218f5f5b8d25762ecd6d2899c490b99ca2a041d1becb68a19aa1a7baa007c2': 'test name test_adabasic_guardrails',
    '03c3fe32d8c04669fe6b0da9567cd069e8e500723210c7378cfa6c2ff1f0284d': 'test name test_adabasic_wave3c',
    '62808d3402e6c39bfd6eeffb098ab85e50370c7440f8f02eaaf5d86ad87373d4': 'test name test_adabasic_wave3d',
    '99017be5c81eb24267dfd3e105380825d0c7865ced2506909f84d951a7abc448': 'test name test_adabasic_w3d3_b6',
    '5cefd50c24fd7c1a78931b6d2cc2be99f4fcd9a8dde6ebaf0e0ccdafd386d43b': 'test name test_adabasic_w3d3_cu162',
    '37ce00c425e094f0ee5e4fddc2fdfe98445b296ae0d2e5d7610d9aaf90f0303e': 'test name test_adabasic_cli',
    'c4e337e88be64f8ec92e10a90b3b1355337d3dc88b2f2674ffc3254874ecb5f2': 'test name test_adabasic_w3d3_b1',
    '66a8a83aa4d96e67ff0d196eaf13d71c6f3794c3b591dcc8ac143f87dbc5efbf': 'test name test_adabasic_wave4b',
}


@functools.lru_cache(maxsize=None)
def name_value(token):
    """Decode a static name, keeping the stanza's original token untouched.

    Dune 3.18.2 src/dune_sexp/lexer.mll, escape_sequence and
    quoted_string_after_escaped_newline (upstream 7b971c877d1403da3d536cc180cdd384c7b26341).
    Templates, block strings and nested name expressions are outside this
    inventory guard's static-name scope and fail closed.
    """
    if token in ("(", ")"):
        raise ValueError("nested registration name")
    if not token.startswith('"'):
        if "%{" in token:
            raise ValueError("template registration name")
        return token  # Backslashes in Dune atoms are literal.
    if len(token) < 2 or not token.endswith('"') or token.startswith(('"\\|', '"\\>')):
        raise ValueError("unsupported quoted registration name")
    text, decoded, index = token[1:-1], [], 0
    simple = {"n": "\n", "r": "\r", "b": "\b", "t": "\t",
              "\\": "\\", "'": "'", '"': '"', "%": "%"}
    while index < len(text):
        if text.startswith("%{", index):
            raise ValueError("template registration name")
        char = text[index]
        index += 1
        if char != "\\":
            decoded.append(char)
            continue
        if index == len(text):
            raise ValueError("unterminated name escape")
        char = text[index]
        index += 1
        if char in simple:
            decoded.append(simple[char])
        elif char == "\n" or (char == "\r" and text[index:index + 1] == "\n"):
            if char == "\r":
                index += 1
            while index < len(text) and text[index] in " \t":
                index += 1
        elif char in "0123456789":
            digits = char + text[index:index + 2]
            if len(digits) != 3 or not re.fullmatch(r"[0-9]{3}", digits) or int(digits) > 255:
                raise ValueError("invalid decimal name escape")
            decoded.append(chr(int(digits)))
            index += 2
        elif char == "x":
            digits = text[index:index + 2]
            if not re.fullmatch(r"[0-9a-fA-F]{2}", digits):
                raise ValueError("invalid hexadecimal name escape")
            decoded.append(chr(int(digits, 16)))
            index += 2
        else:
            raise ValueError("unknown name escape")
    return "".join(decoded)


# Protected names change only when EXPECTED changes; precompute once
# instead of rebuilding the set on every candidate check.
def _protected_names():
    names = set()
    for label in EXPECTED.values():
        parts = label.split(" ", 2)
        if parts[0] in ("test", "tests", "executable", "executables"):
            names.update(parts[2].split())
    return frozenset(names)


_PROTECTED_NAMES = _protected_names()


def _errors_for_parsed(parsed):
    actual = Counter(digest(stanza) for stanza in parsed)
    errors = [f"{label}: expected once, found {actual[key]}"
              for key, label in EXPECTED.items() if actual[key] != 1]

    # Extra stanzas are allowed. A changed duplicate of a protected test is
    # still a collision, even when its original whole stanza remains intact.
    registered = Counter()
    for stanza in parsed:
        if stanza[1] not in ("test", "tests", "executable", "executables"):
            continue
        depth = 0
        for index, token in enumerate(stanza):
            if token == "(":
                depth += 1
            elif token == ")":
                depth -= 1
            elif depth == 2 and token in ("name", "names") and stanza[index - 1] == "(":
                for name in stanza[index + 1:]:
                    if name == ")":
                        break
                    try:
                        registered[name_value(name)] += 1
                    except ValueError as error:
                        errors.append(f"unsupported registration name {name!r}: {error}")
    errors.extend(f"{name}: protected registration appears {registered[name]} times"
                  for name in sorted(_PROTECTED_NAMES) if registered[name] > 1)
    return errors


def inventory_errors(source):
    # Identical sources hit _stanzas_cached; callers with many small
    # variants should use inventory_errors_for_stanzas() to avoid
    # re-tokenizing the unchanged baseline entirely.
    return _errors_for_parsed(stanzas(source))


def inventory_errors_for_stanzas(parsed):
    """Same as inventory_errors() but takes already-parsed stanzas.

    The error computation is identical; skipping the string round-trip
    avoids quadratic re-tokenization of unchanged lines in exhaustive
    loops while running 100% of the same assertions.
    """
    return _errors_for_parsed(list(parsed))


class RegistrationInventoryTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source = Path(__file__).with_name("dune").read_text()
        cls.parsed = stanzas(cls.source)

    def test_current_preserves_every_stanza_once(self):
        self.assertEqual(inventory_errors(self.source), [])
        self.assertEqual(len(self.parsed), len(EXPECTED))
        self.assertEqual(Counter(digest(s) for s in self.parsed),
                         Counter({pin: 1 for pin in EXPECTED}))

    def test_every_pinned_stanza_omission_is_rejected(self):
        for stanza in self.parsed:
            label = EXPECTED[digest(stanza)]
            with self.subTest(registration=label):
                kept = [s for s in self.parsed if s != stanza]
                errors = inventory_errors_for_stanzas(kept)
                self.assertTrue(any(label in e for e in errors), errors)

    def test_every_pinned_stanza_duplication_is_rejected(self):
        for stanza in self.parsed:
            label = EXPECTED[digest(stanza)]
            with self.subTest(registration=label):
                errors = inventory_errors_for_stanzas(self.parsed + [stanza])
                self.assertTrue(any(label in e for e in errors), errors)

    def test_every_pinned_stanza_change_is_rejected(self):
        for stanza in self.parsed:
            label = EXPECTED[digest(stanza)]
            with self.subTest(registration=label):
                changed = list(stanza)
                # Mutate the first non-structural token after the kind.
                for i in range(2, len(changed)):
                    if changed[i] not in ("(", ")"):
                        changed[i] += "_changed"
                        break
                candidate = [tuple(changed) if s == stanza else s
                             for s in self.parsed]
                errors = inventory_errors_for_stanzas(candidate)
                self.assertTrue(any(label in e for e in errors), errors)

    def test_missing_support_is_rejected(self):
        kept = [s for s in self.parsed
                if EXPECTED[digest(s)] != "library name ab_support"]
        self.assertTrue(any("library name ab_support" in e
                            for e in inventory_errors_for_stanzas(kept)))

    def test_changed_action_is_rejected(self):
        changed = self.source.replace("OUNIT_RUNNER sequential",
                                      "OUNIT_RUNNER processes")
        errors = inventory_errors(changed)
        self.assertTrue(any("test_adabasic_cu005" in e for e in errors))

    def test_changed_duplicate_protected_names_are_rejected(self):
        for name in sorted(_PROTECTED_NAMES):
            with self.subTest(name=name):
                for extra in (f"(test (name {name}) (libraries ounit2))",
                              f'(test (name "{name}") (libraries ounit2))',
                              f"(executable (name {name}) (libraries ounit2))"):
                    errors = inventory_errors(
                        self.source + "\n" + extra + "\n")
                    self.assertTrue(any(name in e for e in errors), errors)

    def test_quoted_helper_strings_remain_whole(self):
        quoted = '"a; (b) ' + "\\" + "\n" + ' c"'
        source = '(rule (action (bash ' + quoted + '))) ; ignored\n'
        self.assertEqual(len(stanzas(source)), 1)
        self.assertIn(quoted, stanzas(source)[0])
        with self.assertRaises(ValueError):
            stanzas('(test (name incomplete)')


if __name__ == "__main__":
    unittest.main(verbosity=2)
