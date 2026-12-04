#!/usr/bin/env python3
"""Offline control tests for source-only installed qualification reports."""
# Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

import midnight_product_installed as installed


class SourceCheckReportTest(unittest.TestCase):
    def test_proof_or_compile_claim_refuses_and_preserves_prior_rows(self):
        # Marked subprocess fixtures test report admission, not compiler behavior.
        source = installed.ROOT / 'test/midnight_family/fixtures/map_accounting.cabol'
        checked = {'sourceChecked': True, 'target': 'MIDNIGHT-ZKIR-V1',
                   'compileSucceeded': False, 'artifactReady': False,
                   'deploymentReady': False, 'proofVerified': 'not-requested',
                   'chainOutcome': 'not-requested'}
        for change in ({'proofVerified': 'verified'}, {'compileSucceeded': True}):
            with self.subTest(change=change), tempfile.TemporaryDirectory() as raw:
                base = Path(raw)
                cli = base / 'fixture-cli'
                cli.write_text('explicit offline subprocess fixture')
                args = SimpleNamespace(private_dir=base / 'logs', report=base / 'report.json',
                                       total_timeout=20, command_timeout=5)
                selected = [('c2', 'cabol', cli, source, {}),
                            ('c3', 'cabol', cli, source, {})]
                invocations = []

                def fixture_run(name, command, *, cwd, env, timeout, private_dir):
                    self.assertEqual(name, 'check')
                    self.assertEqual(command, [cli, 'check', source, '--json'])
                    self.assertEqual(set(env), {'PATH', 'CABOL_MIDNIGHT_MAP_READS'})
                    invocations.append(command)
                    result = checked if len(invocations) == 1 else {**checked, **change}
                    (private_dir / 'check.stdout.log').write_text(json.dumps(result))

                with patch.object(installed.processes, 'run_command', fixture_run), \
                        patch.object(installed.signal, 'signal'), \
                        self.assertRaisesRegex(RuntimeError, 'read-only source admission'):
                    installed.source_checks(args, base, base, selected)
                report = json.loads(args.report.read_text())
                self.assertEqual(len(invocations), 2)
                self.assertEqual(len(report['rows']), 1)
                self.assertFalse(report['complete'])
                self.assertEqual(report['proofVerified'], 'not-requested')
                self.assertEqual(report['chainOutcome'], 'not-requested')
                self.assertEqual(report['format'], 'cabol-midnight-product-installed-source-checks')
                self.assertNotIn('nativeVerifiedCalls', report)

    def test_proof_mode_still_requires_profile_before_any_files_are_read(self):
        result = subprocess.run([sys.executable, '-B', str(Path(installed.__file__)),
                                 '--install-root', '/missing-compiler',
                                 '--runtime-root', '/missing-runtime',
                                 '--private-dir', '/missing-logs',
                                 '--report', '/missing-report'],
                                capture_output=True, text=True, timeout=10)
        self.assertEqual(result.returncode, 2)
        self.assertIn('--profile is required unless --source-checks-only', result.stderr)
        self.assertNotIn('Traceback', result.stderr)


if __name__ == '__main__':
    unittest.main()
