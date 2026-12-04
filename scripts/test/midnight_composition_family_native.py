#!/usr/bin/env python3
"""Replay C3 privacy and C4/C5/C7/C8 transfers across the language family.

Compilation uses the real public CLIs. Each existing scenario driver validates
its production descriptor and actual SDK/native proof results. Proof requests
remain serial even when source authors and reviewers work concurrently.
"""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import signal
import sys
import time

from midnight_transfer_native import ROOT, module

FRONTENDS = {
    'cabol': ('cabol.exe', 'cabol'),
    'adabasic': ('adabasic/adabasic_main.exe', 'abas'),
    'pascard': ('pascard/pascard_main.exe', 'pas'),
    'karda': ('karda/karda_main.exe', 'karda'),
    'cardalog': ('cardalog/cardalog_main.exe', 'clog'),
}
SOURCES = {'c3': 'map_private_accounting', 'c4': 'map_transfer',
           'c5': 'map_cross_cell_transfer', 'c7': 'map_private_transfer',
           'c8': 'map_private_cross_cell_transfer'}
EXPECTED_PROOFS = {'c3': 3, 'c4': 11, 'c5': 15, 'c7': 11, 'c8': 16}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--case', choices=tuple(SOURCES), action='append')
    parser.add_argument('--language', choices=tuple(FRONTENDS), action='append')
    parser.add_argument('--install-root', type=Path,
                        help='use immutable installed public CLIs instead of checkout executables')
    for name in ('profile', 'runtime-root', 'native-verifier', 'private-dir'):
        parser.add_argument('--' + name, type=Path, required=True)
    parser.add_argument('--command-timeout', type=int, default=360)
    parser.add_argument('--total-timeout', type=int, default=1800)
    args = parser.parse_args()
    if not 1 <= args.command_timeout <= 600 or not 1 <= args.total_timeout <= 3600:
        raise RuntimeError('command/total deadlines must be within 600/3600 seconds')
    cases = list(dict.fromkeys(args.case or ('c3', 'c4', 'c5')))
    languages = list(dict.fromkeys(args.language or FRONTENDS))
    # Validate the entire selected matrix before starting any proof work.
    selected = []
    descriptor = (ROOT / '_build/default/test/midnight_product/map_promotion/descriptor.exe').resolve(strict=True)
    install = args.install_root.expanduser().resolve(strict=True) if args.install_root else None
    if install is not None and not install.is_relative_to('/nix/store'):
        raise RuntimeError('installed replay requires an immutable Nix compiler output')
    for case in cases:
        for language in languages:
            cli_name, extension = FRONTENDS[language]
            cli = ((install / 'bin' / language) if install else
                   (ROOT / '_build/default/src' / cli_name)).resolve(strict=True)
            source = (ROOT / 'test/midnight_family/fixtures' / f'{SOURCES[case]}.{extension}').resolve(strict=True)
            mapping = None if language == 'cabol' else (
                ROOT / 'test/midnight_family/composition_driver' /
                f'{SOURCES[case]}_{language}_v1.json').resolve(strict=True)
            selected.append((case, language, cli, source, mapping))
    profile = args.profile.expanduser().resolve(strict=True)
    runtime = args.runtime_root.expanduser().resolve(strict=True)
    verifier = args.native_verifier.expanduser().resolve(strict=True)
    os.umask(0o077)
    private = args.private_dir.expanduser().resolve()
    if private.exists() and (not private.is_dir() or any(private.iterdir())):
        raise RuntimeError('private directory must be new or empty')
    if any((parent / '.git').exists() for parent in (private, *private.parents)):
        raise RuntimeError('private directory must be outside every checkout')
    private.mkdir(parents=True, exist_ok=True, mode=0o700)
    private.chmod(0o700)
    family = module('composition_family_supervisor', ROOT / 'scripts/test/midnight_map_family_native.py')
    signal.signal(signal.SIGINT, family.handle_signal)
    signal.signal(signal.SIGTERM, family.handle_signal)
    deadline = time.monotonic() + args.total_timeout
    reports = []
    for case, language, cli, source, mapping in selected:
        remaining = int(deadline - time.monotonic())
        if remaining < 1:
            raise RuntimeError('family scenario total deadline exhausted')
        label = f'{case}-{language}'
        driver = 'midnight_map_private_native.py' if case == 'c3' else 'midnight_transfer_native.py'
        command = [sys.executable, ROOT / 'scripts/test' / driver,
                   '--frontend', language, '--source', source, '--cli', cli,
                   '--descriptor-checker', descriptor, '--profile', profile,
                   '--runtime-root', runtime, '--native-verifier', verifier,
                   '--private-dir', private / label,
                   '--timeout', str(min(240, args.command_timeout))]
        if case != 'c3':
            command.extend(['--case', case])
        if mapping is not None:
            command.extend(['--mapping', mapping])
        print(f'{label}: public source compile and native proof scenario', file=sys.stderr, flush=True)
        family.run_command(label, command, cwd=ROOT, env=family.clean_env(),
                           timeout=min(args.command_timeout, remaining), private_dir=private)
        # Preserve the exact driver output, without adding supervisor metadata.
        report = json.loads((private / f'{label}.stdout.log').read_text())
        count = (report.get('nativeStrictVerifications') if case == 'c3' else
                 report.get('scenario', {}).get('nativeVerifiedTransactions'))
        if count != EXPECTED_PROOFS[case]:
            raise RuntimeError(f'{label} did not report the expected native verification count')
        reports.append({'case': case, 'frontend': language, 'nativeVerifiedTransactions': count,
                        'report': report})
        print(f'{label}: PASS ({count} native verifications)', file=sys.stderr, flush=True)
        (private / 'results.json').write_text(json.dumps({
            'format': 'cabol-midnight-composition-family', 'version': 1,
            'complete': False, 'runs': reports}, indent=2) + '\n')
    result = {'format': 'cabol-midnight-composition-family', 'version': 1,
              'complete': True, 'runs': reports,
              'nativeVerifiedTransactions': sum(row['nativeVerifiedTransactions'] for row in reports),
              'chainSubmitted': False}
    (private / 'results.json').write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result, separators=(',', ':')))
    return 0


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except (RuntimeError, OSError, json.JSONDecodeError) as error:
        print(f'midnight composition family: {error}', file=sys.stderr)
        raise SystemExit(1)
