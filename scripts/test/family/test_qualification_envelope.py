#!/usr/bin/env python3
"""Private envelope controls. Temporary payloads never represent accepted facts."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

import qualification_envelope as envelope


class EnvelopeBoundaryTests(unittest.TestCase):
    def test_strict_json_preserves_finite_values_and_rejects_ambiguous_values(self):
        self.assertEqual(envelope.loads('{"n":1.25,"nested":[0,-2]}'),
                         {'n': 1.25, 'nested': [0, -2]})
        for raw in ['{"a":1,"a":2}', '{"a":1,"\\u0061":2}',
                    '[NaN]', '[Infinity]', '[-Infinity]', '[1e999]',
                    '{"nested":[-1e999]}']:
            with self.subTest(raw=raw), self.assertRaises(envelope.Rejected):
                envelope.loads(raw)

    def test_payload_binds_exact_regular_file_bytes(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            data = b'TEST-ONLY-NOT-EVIDENCE\n'
            (root/'payload').write_bytes(data)
            descriptor = {'file': 'payload', 'bytes': len(data),
                          'sha256': hashlib.sha256(data).hexdigest()}
            self.assertEqual(envelope.payload(root, descriptor), data)
            for mutant in [dict(descriptor, bytes=True), dict(descriptor, bytes=len(data)+1),
                           dict(descriptor, sha256='0'*64), dict(descriptor, extra=0),
                           dict(descriptor, file='../payload'), dict(descriptor, file='/payload')]:
                with self.subTest(mutant=mutant), self.assertRaises(envelope.Rejected):
                    envelope.payload(root, mutant)
            (root/'alias').symlink_to(root/'payload')
            with self.assertRaises(envelope.Rejected):
                envelope.payload(root, dict(descriptor, file='alias'))
            (root/'payload').write_bytes(b'changed after descriptor')
            with self.assertRaises(envelope.Rejected):
                envelope.payload(root, descriptor)

    def test_exact_objects_and_distinct_keys(self):
        self.assertEqual(envelope.fields({'a': 1}, {'a'}, 'test'), {'a': 1})
        for value in [[], None, {'a': 1, 'b': 2}, {}]:
            with self.subTest(value=value), self.assertRaises(envelope.Rejected):
                envelope.fields(value, {'a'}, 'test')
        self.assertEqual(envelope.indexed([{'key': 'a'}, {'key': 'b'}], 'key', 'test'),
                         {'a': {'key': 'a'}, 'b': {'key': 'b'}})
        with self.assertRaises(envelope.Rejected):
            envelope.indexed([{'key': 'a'}, {'key': 'a'}], 'key', 'test')


if __name__ == '__main__':
    unittest.main()
