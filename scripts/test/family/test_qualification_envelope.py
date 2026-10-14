#!/usr/bin/env python3
"""Private envelope controls. Temporary payloads never represent accepted facts."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest
import copy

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

    def test_private_data_keeps_integer_constructor_tags_exact(self):
        for data in [['c', 0, []], ['l', [['c', 1, []]]], ['m', [[['i', 0], ['c', 0, []]]]]]:
            envelope.shape(data, 'data', 'test Data')
        for data in [['c', False, []], ['l', [['c', True, []]]],
                     ['m', [[['c', False, []], ['i', 0]]]], ['c', 0.0, []]]:
            with self.subTest(data=data), self.assertRaises(envelope.Rejected):
                envelope.shape(data, 'data', 'test Data')

    def test_reference_text_matches_each_result_kind(self):
        positives = [('success-unit', 'Success(unit)'), ('success-closure', 'Success(<closure>)'),
                     ('success-other', 'Success(123)'), ('success-other', 'Success(<delay>)'),
                     ('failure', 'Failure("error")'), ('unsupported', 'Unsupported("builtin")')]
        for kind, text in positives:
            envelope.validate_reference_text(kind, text)
        for kind, text in [('failure', 'Success(unit)'), ('unsupported', 'Failure("error")'),
                           ('success-other', 'Success(unit)'), ('success-unit', 'Success(<closure>)'),
                           ('success-closure', 'Success(1)'), ('unknown', 'Success(unit)'),
                           ('failure', 'Failure(unquoted)'), ('success-other', 'Success(nonsense)')]:
            with self.subTest(kind=kind, text=text), self.assertRaises(envelope.Rejected):
                envelope.validate_reference_text(kind, text)

    def test_compile_observation_labels_are_finite_and_lambda_count_nonnegative(self):
        for level in ['O0', 'O1', 'O2', 'O3']:
            for mode in [None, 'host-fold', 'residual', 'fixture-residual']:
                envelope.validate_compile_labels(dict(effective_optimization=level, residual_mode=mode, outer_lambdas=0))
        for level, mode, count in [('O9', None, 0), ('O1', 'unknown', 0), ('O1', None, -1), ('O1', None, True)]:
            with self.subTest(level=level, mode=mode, count=count), self.assertRaises(envelope.Rejected):
                envelope.validate_compile_labels(dict(effective_optimization=level, residual_mode=mode, outer_lambdas=count))

    def test_artifact_logical_paths_bind_the_corresponding_publication_role(self):
        files = [{'role': 'artifact:uplc', 'path': 'artifacts/test.uplc'},
                 {'role': 'artifact:source-map', 'path': 'artifacts/test.uplc.map'}]
        envelope.validate_artifact_path('artifacts/test.uplc', 'artifact:uplc', files)
        envelope.validate_artifact_path('artifacts/test.uplc.map', 'artifact:source-map', files)
        for path, role, rows in [('wrong/test.uplc', 'artifact:uplc', files),
                                 ('artifacts/test.uplc.map', 'artifact:uplc', files),
                                 ('artifacts/test.uplc', 'artifact:compact-uplc', files),
                                 ('artifacts/test.uplc', 'artifact:uplc', files + files[:1])]:
            with self.subTest(path=path, role=role), self.assertRaises(envelope.Rejected):
                envelope.validate_artifact_path(path, role, rows)

    def test_original_manifest_binding_rejects_rewritten_or_missing_capture(self):
        with tempfile.TemporaryDirectory() as directory:
            original = Path(directory)/'UNACCEPTED.json'
            raw = b'{"status":"TEST-ONLY-NOT-EVIDENCE"}\n'
            original.write_bytes(raw)
            envelope.original_manifest(directory, raw)
            with self.assertRaises(envelope.Rejected):
                envelope.original_manifest(directory, raw + b' ')
            original.unlink()
            with self.assertRaises(envelope.Rejected):
                envelope.original_manifest(directory, raw)

    def test_generic_vector_table_requires_actual_inputs_and_exact_inventory(self):
        # Explicit neutral table fixture; never attached to historical evidence.
        rows = [{'id': key, 'input': ['i', index]} for index, key in enumerate(envelope.law.CELL_VECTORS)]
        table = envelope.generic_vector_table({'generic_vectors': rows})
        self.assertEqual(set(table), set(envelope.law.CELL_VECTORS))
        for value in [{}, {'generic_vectors': rows[:-1]}, {'generic_vectors': rows + rows[:1]},
                      {'generic_vectors': list(reversed(rows))},
                      {'generic_vectors': [dict(rows[0], input=['c', False, []])] + rows[1:]}]:
            with self.subTest(value=value), self.assertRaises(envelope.Rejected):
                envelope.generic_vector_table(value)

    def test_profile_transcript_binds_raw_bytes_and_complete_framing(self):
        prefix = b'cabol.family.route-profile/v2\0'
        def part(key, value):
            return b''.join(len(x).to_bytes(8, 'big') + x for x in [key.encode(), value.encode()])
        raw = prefix + part('template.fixed', 'test-compiler') + part('template.slot', 'source')
        digest = hashlib.sha256(raw).hexdigest()
        self.assertEqual(envelope.profile_parts(raw, digest),
                         [('template.fixed', 'test-compiler'), ('template.slot', 'source')])
        for data, sha in [(raw, '0'*64), (raw[:-1], hashlib.sha256(raw[:-1]).hexdigest()),
                          (raw + b'x', hashlib.sha256(raw+b'x').hexdigest()),
                          (b'{}', hashlib.sha256(b'{}').hexdigest())]:
            with self.subTest(data=data), self.assertRaises(envelope.Rejected):
                envelope.profile_parts(data, sha)

    def test_compiler_identity_accepts_alias_but_rejects_other_file_and_hash(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root/'compiler').write_bytes(b'TEST-ONLY executable')
            (root/'alias').symlink_to(root/'compiler')
            (root/'other').write_bytes(b'TEST-ONLY executable')
            sha = hashlib.sha256((root/'compiler').read_bytes()).hexdigest()
            envelope.compiler_identity(str(root/'alias'), str(root/'compiler'), sha)
            for actual, expected in [(str(root/'other'), sha), (str(root/'alias'), '0'*64)]:
                with self.subTest(actual=actual), self.assertRaises(envelope.Rejected):
                    envelope.compiler_identity(actual, str(root/'compiler'), expected)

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

    def test_recursive_closed_shapes_do_not_widen_the_public_core(self):
        diagnostic = {'schema': 'cabol.family.diagnostic/v1', 'code': 'TEST-ONLY',
                      'span': dict(line_start=1, column_start=0, line_end=1, column_end=1)}
        core = {'schema': 'cabol.family.l4-facts/v1', 'publication_input_root': '1'*64,
                'reproducibility_root': '2'*64, 'diagnostic': diagnostic, 'route_enrolled': True}
        # Schema-only fixture: no source, publication, reviewer or accepted bundle.
        envelope.shape(core, envelope.L4_CORE, 'test-only core shape')
        for mutate in [lambda x: x.update(publication_provenance='exact_public_route_v1'),
                       lambda x: x['diagnostic']['span'].update(line_start=True),
                       lambda x: x['diagnostic'].update(extra=0),
                       lambda x: x.update(route_enrolled=False)]:
            wrong = copy.deepcopy(core)
            mutate(wrong)
            with self.assertRaises(envelope.Rejected):
                envelope.shape(wrong, envelope.L4_CORE, 'test-only core shape')

    def test_publisher_uncertainty_is_retained_and_hash_bound(self):
        row = {'schema': 'cabol.family.qualification-publisher/1', 'status': 'UNACCEPTED',
               'candidate_sha256': '1'*64, 'provenance_sha256': '2'*64, 'outcome': 'published',
               'durability': {'state': 'confirmed', 'reason': None}}
        self.assertEqual(envelope.validate_publisher(row, '1'*64, '2'*64), row['durability'])
        uncertain = copy.deepcopy(row)
        uncertain['durability'] = {'state': 'uncertain', 'reason': 'TEST-ONLY injected parent sync failure'}
        self.assertEqual(envelope.validate_publisher(uncertain, '1'*64, '2'*64), uncertain['durability'])
        for mutant in [dict(row, status='RUNNING-UNACCEPTED'), dict(row, candidate_sha256='3'*64),
                       dict(row, durability={'state': 'uncertain', 'reason': None}),
                       dict(row, durability={'state': 'confirmed', 'reason': 'ignored failure'}),
                       dict(row, reviewer='not permitted')]:
            with self.subTest(mutant=mutant), self.assertRaises(envelope.Rejected):
                envelope.validate_publisher(mutant, '1'*64, '2'*64)

    def test_evaluator_result_requires_actual_unit_and_observed_evaluation_rejection(self):
        unit = b'(program 1.1.0 (con unit ()))\n'
        closure = b'(program 1.1.0 (lam arg (con unit ())))\n'
        evaluation_error = b'input.uplc:14:57: Evaluation error: Encountered error term\n'
        type_error = b'Type mismatch: unConstrData((B #626164)) failed: expected Constr, got non-tagged data\n'
        envelope.validate_evaluator_result('exit:0', unit, True, b'({cpu: 1 | mem: 1})\n')
        envelope.validate_evaluator_result('exit:1', b'', False, evaluation_error)
        envelope.validate_evaluator_result('exit:1', b'', False, type_error)
        # The pluc of the 2026-10-14 pin exits 6 for an evaluation error. These
        # are results captured from that evaluator (error term and type fault).
        new_error_term = b'/x/error-term.uplc:1:16: Evaluation error: Encountered error term\n'
        new_type_fault = b'Type mismatch: Expected integer constant\n'
        envelope.validate_evaluator_result('exit:6', b'', False, new_error_term)
        envelope.validate_evaluator_result('exit:6', b'', False, new_type_fault)
        envelope.validate_evaluator_result('exit:6', b'', False, type_error)
        # A returned lambda containing Unit is under-applied, even with exit 0.
        # It is neither demonstrated validator acceptance nor rejection.
        for status, stdout, actual, stderr in [
                ('exit:0', closure, True, b''), ('exit:0', closure, False, b''),
                ('exit:1', unit, True, evaluation_error),
                ('exit:0', b'TEST-ONLY-NON-UNIT', True, b''),
                ('exit:0', unit, False, b''),
                ('exit:1', unit, False, evaluation_error),
                ('exit:1', b'', False, b'input parse failed'),
                ('exit:1', b'', False, b''),
                # New pluc failure classes other than evaluation: parse (2),
                # timeout (3), resource (4), I/O (5), internal (7), and
                # exit 6 without an evaluation diagnostic or with stdout.
                ('exit:2', b'', False, b'x.uplc:1:1: Parse error: Expected LPAREN but found NAME\n'),
                ('exit:2', b'', False, new_error_term),
                ('exit:3', b'', False, new_error_term),
                ('exit:4', b'', False, b'Memory limit exceeded: 1G\n'),
                ('exit:5', b'', False, b'cannot open file\n'),
                ('exit:7', b'', False, new_error_term),
                ('exit:6', b'', False, b''),
                ('exit:6', b'', False, b'Case out of bounds: Case tag 1 out of bounds (have 1 branches)\n'),
                ('exit:6', b'', False, b'x.uplc:1:1: Parse error: Expected LPAREN but found NAME\n'),
                ('exit:6', unit, False, new_error_term),
                ('exit:124', b'', False, b'timed out'),
                ('exit:137', b'', False, b'killed'),
                ('signal:9', b'', False, b''),
                ('failure:timed-out', b'', False, b''),
                ('exit:abc', b'', False, b'')]:
            with self.subTest(status=status, actual=actual), self.assertRaises(envelope.Rejected):
                envelope.validate_evaluator_result(status, stdout, actual, stderr)

    def test_real_pluc_rejections_are_accepted_and_other_classes_are_not(self):
        import shutil, subprocess, tempfile
        if shutil.which('pluc') is None:
            self.skipTest('pluc not on PATH')
        programs = {
            'error-term': b'(program 1.1.0 (lam ctx (error)))\n',
            'type-fault': b'(program 1.1.0 [(builtin addInteger) (con bytestring #00) (con integer 1)])\n',
        }
        with tempfile.TemporaryDirectory() as raw:
            for name, text in programs.items():
                path = Path(raw) / (name + '.uplc')
                path.write_bytes(text)
                done = subprocess.run(['pluc', '--timeout', '15', '--arg', '(con data (I 0))', str(path)],
                                      capture_output=True, timeout=30, check=False)
                status = 'exit:%d' % done.returncode
                with self.subTest(case=name):
                    # Whatever status this pluc uses (1 before, 6 after the pin),
                    # a genuine evaluation failure is a validator rejection.
                    envelope.validate_evaluator_result(status, done.stdout, False, done.stderr)
            bad = Path(raw) / 'bad.uplc'
            bad.write_bytes(b'not uplc')
            done = subprocess.run(['pluc', str(bad)], capture_output=True, timeout=30, check=False)
            with self.assertRaises(envelope.Rejected):
                envelope.validate_evaluator_result('exit:%d' % done.returncode, done.stdout, False, done.stderr)

    def test_copied_payload_map_retains_exact_names_and_bytes(self):
        data = b'TEST-ONLY-NOT-EVIDENCE'
        desc = {'file': 'copied', 'bytes': len(data), 'sha256': hashlib.sha256(data).hexdigest()}
        rows = [{'path': 'source/actual', 'payload': desc}]
        mapping = envelope.mapped_payloads({'copied': data}, rows, 'test')
        public_descriptor = dict(path='source/actual', bytes=len(data), sha256=desc['sha256'])
        self.assertEqual(envelope.mapped_descriptor(mapping, public_descriptor), data)
        for bad in [dict(public_descriptor, path='source/other'), dict(public_descriptor, bytes=True),
                    dict(public_descriptor, sha256='0'*64)]:
            with self.assertRaises(envelope.Rejected):
                envelope.mapped_descriptor(mapping, bad)
        with self.assertRaises(envelope.Rejected):
            envelope.mapped_payloads({'copied': data}, rows + rows, 'test')
        with self.assertRaisesRegex(envelope.Rejected, 'copied payload alias'):
            envelope.mapped_payloads({'copied': data}, rows + [{'path': 'source/other', 'payload': desc}], 'test')


if __name__ == '__main__':
    unittest.main()
