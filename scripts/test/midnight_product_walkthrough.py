#!/usr/bin/env python3
"""Offline walkthrough guards. Optional --compiler PATH parses the exact listing.

No browser, SDK, wallet, prover, network, or credentials are used.
"""
import argparse
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest
from urllib.parse import unquote, urlsplit
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
PAGE = ROOT / 'lode/critical-review/midnight-g5-preprod-direct-2026-10-02/WALKTHROUGH.html'
SOURCE = ROOT / 'examples/midnight/privacy_bulletin_board.cabol'
SEMANTIC_DIGEST = '9e7910ad5a914e610eeae19763acf8f6a55f963e2a7c8990fb042168e827a100'
COMPILER = None
NODE = shutil.which('node')


class Page(HTMLParser):
    def __init__(self, text):
        super().__init__(convert_charrefs=True)
        self.ids, self.links, self.blocks = [], [], {}
        self.block = None
        self.feed(text)

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if 'id' in attrs:
            self.ids.append(attrs['id'])
        if tag == 'a':
            self.links.append(attrs['href'])
        if tag == 'pre':
            self.block = attrs.get('id')
            if self.block:
                self.blocks[self.block] = ''

    def handle_endtag(self, tag):
        if tag == 'pre':
            self.block = None

    def handle_data(self, data):
        if self.block:
            self.blocks[self.block] += data


def semantic_digest(source):
    source = '\n'.join(line.split('*>', 1)[0] for line in source.splitlines())
    tokens = re.findall(r'"[^"\n]*"|[A-Z0-9_-]+|[^\s]', source)
    return hashlib.sha256('\n'.join(tokens).encode()).hexdigest()


class WalkthroughTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.html = PAGE.read_text()
        cls.page = Page(cls.html)
        cls.source = SOURCE.read_text()

    def test_complete_listing_matches_source(self):
        self.assertEqual(self.page.blocks['contract-src'], self.source)

    def test_only_source_presentation_changed(self):
        self.assertEqual(semantic_digest(self.source), SEMANTIC_DIGEST)
        self.assertNotEqual(semantic_digest(self.source.replace('VALUE 0.', 'VALUE 2.', 1)), SEMANTIC_DIGEST)
        self.assertNotRegex(self.source, r'(?m)^      \*[^>]')

    def test_source_guard_matches_current_bytes(self):
        guard = self.page.blocks.get('compile-guard')
        if guard is not None:
            self.assertIn(hashlib.sha256(SOURCE.read_bytes()).hexdigest(), guard)

    def test_local_links_and_fragments(self):
        self.assertEqual(len(self.page.ids), len(set(self.page.ids)))
        for href in self.page.links:
            url = urlsplit(href)
            if url.scheme:
                self.assertEqual(url.scheme, 'https')
                continue  # Deliberately no network link checks.
            target = (PAGE.parent / unquote(url.path)).resolve() if url.path else PAGE
            self.assertTrue(target.is_file(), href)
            if url.fragment:
                self.assertIn(unquote(url.fragment), Page(target.read_text()).ids, href)

    def test_accessible_self_contained_privacy_graph(self):
        match = re.search(r'<svg\b.*?</svg>', self.html, re.S)
        self.assertIsNotNone(match)
        svg = ET.fromstring(match.group())
        self.assertEqual(svg.attrib['role'], 'img')
        labels = svg.attrib['aria-labelledby'].split()
        ids = {node.attrib.get('id') for node in svg.iter()}
        self.assertTrue(set(labels).issubset(ids))
        text = ' '.join(svg.itertext()).lower()
        for label in ['author secret', 'decrypted', 'witness', 'domain', 'encrypted',
                      'password', 'prover', 'wallet seed', 'signed transaction',
                      'proof', 'chain', 'indexer', 'message', 'status', 'metadata']:
            self.assertIn(label, text)
        self.assertNotRegex(self.html, r'<script\b[^>]*src=|<link\b[^>]*href=')
        self.assertNotIn('http', ''.join(node.attrib.get('href', '') for node in svg.iter()))

    def test_mobile_and_keyboard_semantics(self):
        self.assertIn('name="viewport"', self.html)
        self.assertIn('@media(max-width:700px)', self.html)
        self.assertIn(':focus-visible', self.html)
        self.assertIn('prefers-reduced-motion', self.html)
        self.assertIn('<summary>', self.html)
        self.assertIn('tabindex="0"', self.html)

    def test_names_and_privacy_limits(self):
        text = re.sub(r'<[^>]+>', '', self.html)
        for phrase in ['JavaScript itself does not rename properties',
                       'get_local_witness', 'post_message', 'unnamed', 'x_',
                       'hash is not encryption', 'linked', 'plaintext',
                       'transaction history', 'network anonymity']:
            self.assertIn(phrase, text)

    def test_current_product_and_historical_recipe_are_distinct(self):
        text = re.sub(r'<[^>]+>', '', self.html)
        self.assertNotIn('CABOL currently has no deploy command', text)
        self.assertIn('cabol deploy is now implemented', text)
        usage = (ROOT / 'USAGE.md').read_text()
        self.assertIn('only when no product selection is present', usage)
        self.assertIn('`--midnight-summary-json` explicitly selects', usage)
        self.assertIn('`devnet` maps to the SDK local-ledger identity `undeployed`', usage)

    def test_shell_syntax(self):
        for block in re.finditer(r'<pre data-language="bash" id="([^"]+)"', self.html):
            result = subprocess.run(['/bin/bash', '-n'], input=self.page.blocks[block[1]],
                                    text=True, capture_output=True, timeout=10,
                                    env={'PATH': '/usr/bin:/bin'})
            self.assertEqual(result.returncode, 0, block[1] + ': ' + result.stderr)

    @unittest.skipUnless(NODE, 'Node is unavailable for JavaScript syntax checks')
    def test_javascript_syntax(self):
        for block in re.finditer(r'<pre data-language="javascript" id="([^"]+)"', self.html):
            result = subprocess.run([NODE, '--input-type=module', '--check'],
                                    input=self.page.blocks[block[1]], text=True,
                                    capture_output=True, timeout=10,
                                    env={'PATH': '/usr/bin:/bin'})
            self.assertEqual(result.returncode, 0, block[1] + ': ' + result.stderr)

    @unittest.skipUnless(NODE, 'Node is unavailable for witness configuration check')
    def test_documented_witness_configuration(self):
        configs = [json.loads(block) for block in re.findall(
            r'```json\n(.*?)\n```', (ROOT / 'USAGE.md').read_text(), re.S)]
        config, = [value for value in configs if isinstance(value, dict)
                   and value.get('format') == 'cabol-midnight-witness-config']
        # Execute the documented data mapping with deterministic test bytes only.
        script = '''
import assert from 'node:assert/strict';
import { prepareWitnesses } from './runtime/midnight/witnesses.mjs';
const config = CONFIG;
const abi = { witnessCallbacks: [{ sourceName: 'GET-LOCAL-WITNESS',
  compactName: 'get_local_witness', arguments: [], returnType: 'Bytes<32>' }] };
const fresh = await prepareWitnesses({ abi, config,
  randomBytes: length => new Uint8Array(length).fill(7) });
assert.deepEqual(fresh.initialPrivateState.secretKey, new Uint8Array(32).fill(7));
const [next, value] = fresh.witnesses.get_local_witness({ privateState: fresh.initialPrivateState });
assert.deepEqual(value, next.secretKey);
const existing = await prepareWitnesses({ abi, config, initialPrivateState: next,
  randomBytes: length => new Uint8Array(length).fill(9) });
assert.deepEqual(existing.initialPrivateState.secretKey, value);
const wrong = structuredClone(config);
wrong.callbacks['GET-LOCAL-WITNESS'] = wrong.callbacks.get_local_witness;
delete wrong.callbacks.get_local_witness;
await assert.rejects(prepareWitnesses({ abi, config: wrong }),
  { code: 'MIDNIGHT-PRODUCT-WITNESS' });
'''.replace('CONFIG', json.dumps(config))
        result = subprocess.run([NODE, '--input-type=module'], input=script,
                                cwd=ROOT, text=True, capture_output=True, timeout=10,
                                env={'PATH': '/usr/bin:/bin'})
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_compiler_parses_exact_listing(self):
        if not COMPILER:
            self.skipTest('Pass --compiler PATH for the bounded parser check')
        with tempfile.TemporaryDirectory(prefix='cabol-walkthrough-') as directory:
            source = Path(directory) / 'board.cabol'
            source.write_text(self.page.blocks['contract-src'])
            result = subprocess.run([COMPILER, 'parse', str(source)], text=True,
                                    capture_output=True, timeout=30,
                                    env={'PATH': '/usr/bin:/bin', 'TMPDIR': directory})
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--compiler')
    args, remaining = parser.parse_known_args()
    COMPILER = str(Path(args.compiler).resolve()) if args.compiler else None
    unittest.main(argv=[__file__, *remaining])
