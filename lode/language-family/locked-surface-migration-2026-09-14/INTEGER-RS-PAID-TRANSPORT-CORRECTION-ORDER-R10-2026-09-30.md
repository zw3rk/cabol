# I-RS paid — R10 transport correction order

**Status:** authored, awaiting review. **Authority:** delta correction to the R9
execution and supervisor disposition order (commit `90219dc6beeecc0d1dc875754c5c767c674198b2`,
document SHA-256 `e218cb44b711fc2c08285fe6ec674c128438fa63b72ba32e055b17602839a194`,
independent review ACCEPT at commit `e6fbb8976a3606a86bae8e9d738a1037887c8367`,
dossier REVIEW.md SHA-256 `0f754b68720685108581bf67d2f46ee487dbb433ed8704557852e925def9f7aa`).

## 1. Defect

The R9 order's Appendix T (frozen at 8446 bytes, SHA-256
`5a64f0cb82bdca9d87bef02cbd141b2ec33dc326bbd29166a4b5b1fc5f62eea9`) contains a
deterministically unsatisfiable namespace-equality check. Its `observed` inventory (built via
`EXT.rglob('*')`) yields the `inputs/` directory itself as the bare key `inputs`. The line-116
filter `not k.startswith('inputs/')` excludes the 33 `inputs/<name>` file keys but not the bare
`inputs` directory key. Line 115 requires `inputs/` present (directory, mode 0700); line 114 is the external-root mode check. Therefore the
line-116 check `need({k for k in observed if k != '.' and not k.startswith('inputs/')} ==
set(FILES), 'external namespace')` is **unsatisfiable whenever `inputs/` exists**.

The controller discovered this defect at transport time on 2026-09-29. The L→T transport was
invoked mechanically from the order worktree (exact argv, shlex-joined); L authenticated the
order hash and exec'd T; T failed at its own line-116 check **before any write**. Verified after
the run: `execution/`, `outer/`, `run/`, checkout `_build/` all absent; external namespace
unchanged; fresh roots exactly empty. **No execution attempt was consumed.**

## 2. Correction

Appendix T of the R9 order is replaced in its entirety by the corrected Appendix T below
(8465 bytes, SHA-256 `393e23ad4204089db56ed321ff1b270cd8d41354e141cfa18337f7f54a00d33c`). The delta from the frozen T is exactly one filter term:
the line-116 set-comprehension filter changes from
`not k.startswith('inputs/')` to `not (k == 'inputs' or k.startswith('inputs/'))`.
No other byte changes. The corrected T compiles cleanly (AST-verified).

## 3. Preserved state (reusable — no re-materialization)

All R9 prelaunch duties 1–4 were completed and verified before the transport attempt, and the
failed T run consumed nothing. The following state is preserved and reused by this order:

- Detached production checkout `/private/tmp/cabol-stage1-rs-paid-measurement-r9-20260927`
  (measurement HEAD `64704bf901cd85bbefdcd166fc7fcb59090bfbb4`, clean projection 6498978 bytes
  SHA-256 `f63cdf4a688ab9c9…` with the R-2 reflog exclusion — recomputed and verified 2026-09-29)
  with the three-file overlay materialized (`git status` exactly ` M Makefile`,
  ` M test/backend/dune`, `?? test/backend/test_residual_paid_integer.ml`).
- External namespace `/private/tmp/stage1-rs-paid-measurement-r9-20260927` (0700) populated:
  `inputs/` (33 files, all pin-verified), `measure.py` (25278, `27f38a89…`), `admission.json`
  (711, `1837a593…`), `outer-supervisor.py` (25574, `9278b099…`).
- Fresh receipt root `/private/tmp/stage1-rs-paid-materialization-r9-receipts-20260927` (0700, empty).
- Fresh controller handoff root `/private/tmp/stage1-rs-paid-materialization-r9-controller-20260927`
  (0700, empty).
- Order worktree `/private/tmp/cabol-stage1-rs-paid-r9-order-20260927` (registered, branch
  `stage1/rs-paid-r9-order-20260927`).

All R9 preservation, static-input, and authorization constraints remain binding unchanged.

## 4. Transport and launch after review

After this order's independent review ACCEPT is committed (sole parent = this order's commit),
the controller runs Appendix L′ (below) from the order worktree via `shlex.join` over the exact
argv `python3 -B -c L′ R10_COMMIT R10_SHA R9_REVIEW_COMMIT R9_REVIEW_SHA`, from
`/private/tmp/cabol-stage1-rs-paid-r9-order-20260927`. L′ authenticates **this** R10 order
document and execv's the corrected Appendix T with the same argv (which T's own checks require
unchanged — T authenticates the R9 order and review via its argv). The R9 order's exact-L
requirement is **superseded for this single substitution** by L′; every other R9 constraint
(authorization schema, lease requirements, preservation checks, execution protocol, process
bounds) applies unchanged. The `cabol.rs-paid-r9-source-transport.v1` record's `argv` field
captures the complete L′ invocation (including the L′ source bytes as the `-c` argument), and
its `files` field maps the three copied relative names exactly as the R9 order prescribes.

## Appendix L′ — corrected small source loader

Use these exact UTF-8 source bytes including the final LF. The delta from the frozen Appendix L
(87df53f6, 711 bytes) is exactly the document path (R10 instead of R9). Size: **711 bytes**.
SHA-256: `b0cfe385f8e16d45cff3a27434960848fe153665a9e4b0807085d1274a4b6ea1`.

```python
import hashlib,os,subprocess,sys
p='lode/language-family/locked-surface-migration-2026-09-14/INTEGER-RS-PAID-TRANSPORT-CORRECTION-ORDER-R10-2026-09-30.md'
if len(sys.argv)!=5: raise RuntimeError('four data arguments required')
r=subprocess.run(['git','-c','core.hooksPath=/dev/null','show',sys.argv[1]+':'+p],capture_output=True,timeout=30,check=True)
if r.stderr or hashlib.sha256(r.stdout).hexdigest()!=sys.argv[2]: raise RuntimeError('order hash mismatch')
m=b'\n## Appendix T '
if r.stdout.count(m)!=1: raise RuntimeError('ambiguous transport fence')
s=r.stdout.split(m,1)[1].split(b'```python\n',1)[1].split(b'\n```',1)[0]+b'\n'
os.execv(sys.executable,[sys.executable,'-B','-c',s.decode(),*sys.argv[1:]])

```

## Appendix T — corrected immutable source transport

Use these exact UTF-8 source bytes including the final LF. Size: **8465 bytes**. SHA-256: `393e23ad4204089db56ed321ff1b270cd8d41354e141cfa18337f7f54a00d33c`.

```python
#!/usr/bin/env python3
"""Exclusive immutable-Git transport only; never execute the supervisor."""
import hashlib
import json
import os
from pathlib import Path
import re
import signal
import stat
import subprocess
import sys

REPO = Path('/private/tmp/cabol-stage1-rs-paid-r9-order-20260927')
EXT = Path('/private/tmp/stage1-rs-paid-measurement-r9-20260927')
DEST = EXT/'execution'
BASE = '83f5492e63fc2cdb240d136a57e903b66928cb9a'
ACTUAL = '624c181016c20dab458556963dd7f574c8452572'
DOC = 'lode/language-family/locked-surface-migration-2026-09-14/INTEGER-RS-PAID-EXECUTION-DISPOSITION-ORDER-R9-2026-09-27.md'
REVIEW = 'lode/critical-review/stage1-rs-paid-r9-execution-order-review-kimi-2026-09-27/REVIEW.md'
STATE = 'lode/critical-review/stage1-rs-paid-r8-actual-review-astra-2026-09-21/retained-state.json'
INPUT_SHA = { 'admission-order-review.md': '84d2c4dae4062979baf976f1491fe3dcf3be1b372bc83a1dd5328e5c4b761d74',
 'admission-order.md': '7a25c38ba1ec6762607aaf54eeec02439f6eb2d62379782e38d729a37ac40f9f',
 'admission-review.md': '0a86002a636f470244d69dfa00b2874bff15cd9ad335bf946a1ee3ef9e840719',
 'disposition-review.md': '219911cb8fa8501b7852ae0c58da65fd8ee840d9b945eba663708f3a335922d9',
 'disposition.md': '5d6a3af3b17849f128538161d5e295c145819a523e99b57e6b03d7f333b9c959',
 'finite-red.md': 'a8350a4a142e1bc9f12177611b7531276f8f4cf6b958c51810a3f26471c464c8',
 'freeze-review.md': '7715092a40b2288341cce64c6d123e75d4dd7f1bbcb32c2d72339bf3813b0f3d',
 'freeze.md': 'fa7126ce36088543d10493158554cdc8e26747e9e9e0de7a9b44dc0565dd916c',
 'materialization-r2-order.md': '7e1e994318d456405acacb3437097b5e80cca3e4567ada669574eb8a40af3f88',
 'materialization-r2-rejection.md': '9bf49fdecb1ffa0b2adb1a8f38c3e7036b219479bc1bc90d33f63908fc25e07a',
 'materialization-r2-review.md': '4463875e0147c3f58c3effcf28628c01ab50fa9579a65021703afd1b88794bb9',
 'materialization-r3-order.md': 'c022c920ad51c54682c12df30bd833b4061abb7f4db57149de678f2daba34aa1',
 'materialization-r3-rejection.md': '5ccd85d39dac84240dcf4a8629f163dc478fc33c7b7413c7af3bf52e6330cab7',
 'materialization-r3-review.md': '8d9d81dc45f05eb0123542e521f5283ef159f2cc150e7b2530a7c9a8fbba2ceb',
 'materialization-r4-order.md': 'f345165709ce88ab9d572fdb92cd671c04497fd9fe6a506c5fbf042a380cb548',
 'materialization-r4-rejection.md': '1e30a0eba207982f2b95a7a2dfe14e5efb1654b8052e6bf6470bc3989e28b983',
 'materialization-r4-review.md': '30a881a4e481d38d14acec7a65cf26eb1f135dd5db024dc8db97bb282a52c89b',
 'materialization-r5-order.md': '109c236f853a3f1e8d0fb69163d0d8e6abb908fa9998ac9916f09fb5140c3f2b',
 'materialization-r5-rejection.md': 'eb7d05b381fdabc4ce1973acfc33f99864384cf1c1011f7464bf48e126b3ce53',
 'materialization-r6-order.md': 'a52498be966607a0ff146092a92127731ca315f761b0970d23102d94348b2425',
 'materialization-r6-rejection.md': 'b0def502b1187a6863ef3da6c38df30680e0435e73cbff6d57f5407231085c2a',
 'materialization-r6-review.md': '28daa4faf2ae7042d20982f042ff6a6a550072e9b92256610abc191d98632bca',
 'materialization-r7-order.md': 'bb6507cfca4422bebf9b1f84ae01b70ec0fad2b431ddb78bdf9bb058076f207d',
 'materialization-r7-rejection.md': 'fe25b3da2d861b5f7ebd1492da547ed5e79bdbafd220ed48499f96d0064bcdfa',
 'materialization-r7-review.md': '49c4657afa27e71261ba33c277c9f220336c9b95563f523e7f34ddca62512e48',
 'materialization-r8-order.md': '0c6ae5fc9544bd7336091a4d3bcd23346b106bb4557b47f506d17683d13a4a55',
 'materialization-r8-review.md': '1d782cbd47075e698b9d4d315aaf25dbad98ca8f86a9a2547d76c6c85e695353',
 'measurement-order-review.md': 'd640e4bc29ff14422c105a6c5265105dc62d4d0dbe687aa1acf9d173065f2c41',
 'measurement-order.md': '3c361487347917d1128aca8506e2d1074461ea8a77cb43919d7bd0b981a7d1b7',
 'process-model-order.md': 'c828147700b6cb7bb6a691a8249ddfd98865ef076401d1179f7a9d7fe3b0c3ff',
 'process-model-review.md': 'e3ec733c24c0dd88432cde3cc5813d399c93cf0696daa926ce76a0faebf3dfc0',
 'steering.goal': '423a6efc7642d071988736dfcef7ef8355c01a3cdc08e7766bf0fac3213850ee',
 'validity-runtime-review.md': '8b632350a9dac3d879de7a7122f1a24764dcf63b70d30add1b91b23b9b78e012'}
FILES = {'measure.py': (25278, '27f38a892c7083e034e09da7fc02c43f96f187894d0527747957efc6007a1c73'),
         'admission.json': (711, '1837a5932337ec7a95c9a745abb94763c9b5bdde9afd02edb2c92df9df828674'),
         'outer-supervisor.py': (25574, '9278b0996ebf4ab060e20aed10851163df23147e87fd7823459213a2df0d0fdc')}


def need(ok, why):
    if not ok:
        raise RuntimeError(why)


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def git(*args):
    p = subprocess.run(['git', '-c', 'core.hooksPath=/dev/null', *args], cwd=REPO,
                       env=dict(os.environ, GIT_OPTIONAL_LOCKS='0'),
                       capture_output=True, timeout=30, check=False)
    need(p.returncode == 0 and not p.stderr, 'Git source read failed: ' + repr(args))
    return p.stdout


def body(raw, label):
    marker = ('\n## Appendix ' + label + ' ').encode()
    need(raw.count(marker) == 1, 'ambiguous appendix')
    return raw.split(marker, 1)[1].split(b'```python\n', 1)[1].split(b'\n```', 1)[0] + b'\n'


def alarm(signum, frame):
    raise RuntimeError('source transport 180-second bound')


signal.signal(signal.SIGALRM, alarm)
signal.alarm(180)
need(Path.cwd().resolve() == REPO, 'transport cwd')
need(len(sys.argv) == 5, 'four exact data arguments')
order, order_sha, review, review_sha = sys.argv[1:]
need(all(re.fullmatch('[0-9a-f]{40}', x) for x in (order, review)), 'commit syntax')
need(all(re.fullmatch('[0-9a-f]{64}', x) for x in (order_sha, review_sha)), 'hash syntax')
doc = git('show', order + ':' + DOC)
accepted = git('show', review + ':' + REVIEW)
need(sha(doc) == order_sha and sha(accepted) == review_sha, 'accepted source hashes')
need(git('show', '-s', '--format=%P', order).decode().strip() == BASE, 'author parent')
need(git('diff', '--name-status', BASE, order).decode().splitlines() == ['A\t' + DOC], 'document ACL')
need(git('show', '-s', '--format=%P', review).decode().strip() == order, 'review parent')
source = body(doc, 'S')
header = doc.split(b'\n## Appendix S ', 1)[1].split(b'```python\n', 1)[0]
need(('Size: **' + str(len(source)) + ' bytes**. SHA-256: `' + sha(source) + '`').encode() in header,
     'supervisor fence identity')
state = git('show', ACTUAL + ':' + STATE)
need(sha(state) == '7f5833a3d9eb98a28ef49c5d68529611a7c350dbf5706e79c33aa8b7a20b9771'
     and state == git('show', BASE + ':' + STATE), 'accepted external baseline')
need(EXT.resolve(strict=True) == EXT and stat.S_ISDIR(EXT.lstat().st_mode), 'external namespace')
need(not os.path.lexists(DEST), 'execution attempt already consumed')
observed = {'.': dict(directory=True, mode=stat.S_IMODE(EXT.lstat().st_mode))}
for p in sorted(EXT.rglob('*')):
    m = p.lstat().st_mode
    need(p.resolve(strict=True) == p and (stat.S_ISDIR(m) or stat.S_ISREG(m)), 'unsafe static input')
    observed[p.relative_to(EXT).as_posix()] = (dict(directory=True, mode=stat.S_IMODE(m)) if stat.S_ISDIR(m)
        else dict(bytes=p.stat().st_size, sha256=sha(p.read_bytes()), mode=stat.S_IMODE(m)))
need(observed['.'] == dict(directory=True, mode=0o700), 'external root mode')
need(observed.get('inputs') == dict(directory=True, mode=0o700), 'inputs root mode')
need({k for k in observed if k != '.' and not (k == 'inputs' or k.startswith('inputs/'))} == set(FILES),
     'external namespace')
for name, (size, digest) in FILES.items():
    need(observed.get(name) == dict(bytes=size, sha256=digest, mode=0o600), 'external file: ' + name)
need({k[len('inputs/'):] for k in observed if k.startswith('inputs/')} == set(INPUT_SHA),
     'inputs namespace')
for name, digest in INPUT_SHA.items():
    entry = observed.get('inputs/' + name)
    need(entry is not None and entry['mode'] == 0o600 and entry['sha256'] == digest,
         'static input: ' + name)
os.umask(0o077)
DEST.mkdir(mode=0o700)
files = {'order.md': doc, 'review.md': accepted, 'supervisor.py': source}
for name, raw in files.items():
    with (DEST/name).open('xb') as f:
        f.write(raw)
        f.flush()
        os.fsync(f.fileno())
    need((DEST/name).read_bytes() == raw and stat.S_IMODE((DEST/name).lstat().st_mode) == 0o600, 'copy identity')
need({p.name for p in DEST.iterdir()} == set(files), 'transport namespace')
print(json.dumps(dict(schema='cabol.rs-paid-r9-source-copy.v1',
                     files={n: dict(bytes=len(b), sha256=sha(b)) for n,b in files.items()},
                     execution_authorized=False), sort_keys=True), flush=True)
```
