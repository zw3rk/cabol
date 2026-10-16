#!/usr/bin/env python3
"""Bounded ownership and interruption checks for the local Kalxas probe."""
# Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import time
import unittest


class LifecycleSignalTest(unittest.TestCase):
    def test_sigterm_stops_owned_cli_process_group(self):
        with tempfile.TemporaryDirectory(prefix='cabol-kalxas-signal-') as raw:
            directory = Path(raw)
            pid_file = directory / 'cli.pid'
            fake_cli = ("import os,pathlib,subprocess,sys,time;"
                        "child=subprocess.Popen([sys.executable,'-c','import time;time.sleep(30)']);"
                        "pathlib.Path(sys.argv[1]).write_text(str(os.getpid())+' '+str(child.pid));"
                        "time.sleep(30)")
            probe = (
                "import sys,time;sys.path.insert(0,sys.argv[1]);"
                "import midnight_kalxas_product_lifecycle as p;"
                "p.parser=lambda:type('P',(),{'parse_args':lambda self:None})();"
                "p.dispatch=lambda unused:p.chain.run_cli('fake-cli',"
                "[sys.executable,'-c',sys.argv[2],sys.argv[3]],"
                "env={'PATH':'/usr/bin:/bin'},cwd=p.ROOT,"
                "deadline=time.monotonic()+20,timeout=20);"
                "p.main()"
            )
            parent = subprocess.Popen([sys.executable, '-c', probe,
                                       str(Path(__file__).parent), fake_cli, str(pid_file)],
                                      stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            leader = None
            try:
                deadline = time.monotonic() + 5
                while not pid_file.exists() and parent.poll() is None and time.monotonic() < deadline:
                    time.sleep(0.02)
                self.assertTrue(pid_file.exists(), 'fake CLI did not start')
                leader = int(pid_file.read_text().split()[0])
                parent.send_signal(signal.SIGTERM)
                parent.communicate(timeout=8)
                self.assertEqual(parent.returncode, 128 + signal.SIGTERM)
                deadline = time.monotonic() + 3
                while time.monotonic() < deadline:
                    try:
                        os.killpg(leader, 0)
                    except ProcessLookupError:
                        break
                    time.sleep(0.02)
                else:
                    self.fail('owned fake CLI process group survived probe SIGTERM')
            finally:
                if parent.poll() is None:
                    parent.kill()
                    parent.communicate(timeout=3)
                if leader is not None:
                    try:
                        os.killpg(leader, signal.SIGKILL)
                    except ProcessLookupError:
                        pass


if __name__ == '__main__':
    unittest.main()
