#!/usr/bin/env python3
"""Verify the publishable site/ directory (cabol.dev).

Exit 0 only if every check passes. Covers, among the original checks:
  - strict CSP on both pages: no script-src 'unsafe-inline', every inline
    <script> SHA-256 hash exactly matches the CSP list, zero on*= attributes
  - no javascript:/vbscript: href/src, every #fragment resolves to an id
  - favicon.svg parses as XML with no <script>, on* attrs, or external refs
  - visible headlines / cover badge and embedded WAVE4E JSON vs wave4e
    COMPARISON.md; midnight embedded data vs manifest.json + COMPARISON.md;
    data-blaster-closed vs lode/BLASTER_STATUS.json
  - zero forbidden jargon (cardano_ir, legacy-cps, CBL-CIR-FALLBACK, Exec-IR)
  - node --check on every inline script block in both pages
  - regression checks for tab focus preservation, focus indicators, honest
    simulation labelling, and derived (not hand-written) wave4e headlines
"""
import base64
import hashlib
import json
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from html.parser import HTMLParser
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SITE = ROOT / "site"
FORBIDDEN = ["cardano_ir", "Cardano_ir", "legacy-cps", "CBL-CIR-FALLBACK", "Exec-IR"]
DISPLAY = {"cabol": "CABOL", "pascard": "PasCard", "adabasic": "AdaBasic",
           "cardalog": "CardaLog", "karda": "Karda", "cardaql": "CardaQL",
           "uplc": "uplC", "spada": "SPADA", "forthano": "Forthano",
           "lamada": "LamAda", "linada": "LinAda", "adatalk": "AdaTalk", "objuplc": "Obj-uplC",
           "pebble": "Pebble",
           "aiken": "Aiken", "scalus": "Scalus", "moist": "Moist",
           "plinth": "Plinth", "plutarch": "Plutarch", "opshin": "OpShin"}

failures = []


def check(label, ok, detail=""):
    print(("PASS " if ok else "FAIL ") + label + (f"  ({detail})" if detail and not ok else ""))
    if not ok:
        failures.append(label)


class PageParser(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.anchors = []
        self.links = []           # (href, rel) for every <link>
        self.assets = []          # (tag, attr, value)
        self.scripts = []
        self.metas = []
        self.ids = set()
        self.on_attrs = []        # (tag, attr)
        self._in_script = False
        self._buf = []

    def handle_starttag(self, tag, attrs):
        d = dict(attrs)
        if "id" in d and d["id"]:
            self.ids.add(d["id"])
        for name in d:
            if name.lower().startswith("on") and len(name) > 2:
                self.on_attrs.append((tag, name))
        if tag == "a":
            self.anchors.append(d)
        if tag == "link":
            self.links.append((d.get("href") or "", d.get("rel") or ""))
        if tag == "meta":
            self.metas.append(d)
        for attr in ("href", "src"):
            if attr in d and d[attr] is not None:
                self.assets.append((tag, attr, d[attr]))
        if tag == "script" and "src" not in d:
            self._in_script = True
            self._buf = []

    def handle_data(self, data):
        if self._in_script:
            self._buf.append(data)

    def handle_endtag(self, tag):
        if tag == "script" and self._in_script:
            self.scripts.append("".join(self._buf))
            self._in_script = False


def parse(html_text):
    p = PageParser()
    p.feed(html_text)
    return p


def inline_script_blocks(html_text):
    """Exact bytes between <script> and </script> for scripts without src."""
    out = []
    for m in re.finditer(r"<script([^>]*)>(.*?)</script>", html_text, re.DOTALL):
        if "src=" in m.group(1):
            continue
        out.append(m.group(2))
    return out


def relativize_paths(value):
    """Mirror gen_midnight_shootout.relativize_paths (keep in sync).

    Embedded shootout data is published with local-machine path prefixes
    stripped; the on-disk bench manifest keeps the raw absolute paths.
    Comparing the two therefore normalizes both sides identically.
    """
    if isinstance(value, str):
        s = value
        s = s.replace("/Users/angerman/Projects/zw3rk/cabol-wt-v07-midnight-prover/", "")
        s = s.replace("/Users/angerman/Projects/zw3rk/cabol/", "")
        s = s.replace("/Users/angerman/Projects/zw3rk/", "")
        s = s.replace("/Users/angerman/Projects", "the local projects tree")
        s = re.sub(r"/Users/[^/\s\"']+/", "~/", s)
        return s
    if isinstance(value, list):
        return [relativize_paths(v) for v in value]
    if isinstance(value, dict):
        return {k: relativize_paths(v) for k, v in value.items()}
    return value


def sha256_b64(text):
    return "'sha256-" + base64.b64encode(
        hashlib.sha256(text.encode("utf-8")).digest()).decode("ascii") + "'"


def csp_directives(parser):
    for m in parser.metas:
        if (m.get("http-equiv") or "").lower() == "content-security-policy":
            content = m.get("content") or ""
            dirs = {}
            for part in content.split(";"):
                toks = part.split()
                if toks:
                    dirs[toks[0].lower()] = toks[1:]
            return content, dirs
    return None, {}


def parse_wave4e(text):
    """{(contract, level, id): {rank, flat, cpu, mem, fee}} from COMPARISON.md."""
    rows = {}
    for m in re.finditer(
            r"\|\s*(auction|vesting|escrow|minting)\s*\|\s*(\d+)\s*\|\s*"
            r"(O1|O3|O3-unchecked|external)\s*\|\s*([a-z]+)\s*\|[^|]+\|"
            r"\s*([\d,]+)\s*\|\s*([\d,]+)\s*\|\s*([\d,]+)\s*\|\s*([\d,]+)\s*\|", text):
        contract, rank, level, cid, flat, cpu, mem, fee = m.groups()
        rows[(contract, level, cid)] = {
            "rank": int(rank),
            "flat": int(flat.replace(",", "")), "cpu": int(cpu.replace(",", "")),
            "mem": int(mem.replace(",", "")), "fee": int(fee.replace(",", ""))}
    return rows


def main():
    index_path = SITE / "index.html"
    favicon_path = SITE / "favicon.svg"
    shootout_path = SITE / "midnight-shootout.html"

    for path in (index_path, favicon_path, shootout_path):
        check(f"exists non-empty: {path.relative_to(ROOT)}",
              path.is_file() and path.stat().st_size > 0)
    if failures:
        print(f"\n{len(failures)} failure(s)")
        return 1

    index = index_path.read_text(encoding="utf-8")
    shootout = shootout_path.read_text(encoding="utf-8")
    parsed = {"index.html": parse(index), "midnight-shootout.html": parse(shootout)}
    texts = {"index.html": index, "midnight-shootout.html": shootout}

    for term in FORBIDDEN:
        check(f"no forbidden jargon {term!r} in site/index.html", term not in index)
    check('index links favicon.svg', 'href="favicon.svg"' in index)

    # --- no local-machine absolute path leaks in published HTML ---
    # Regression guard for the 310-path midnight-shootout leak: published
    # pages (source site/ and the staged deploy copies) must never carry
    # /Users/<name>/… strings. The staged tree is gitignored output, so
    # it is only checked when present.
    leak_targets = sorted(SITE.glob("*.html"))
    public_main = ROOT / "site" / "deploy" / "public" / "main"
    if public_main.is_dir():
        leak_targets += sorted(public_main.glob("*.html"))
    public_turbo = ROOT / "site" / "deploy" / "public" / "turbo"
    if public_turbo.is_dir():
        leak_targets += sorted(public_turbo.glob("*.html"))
    for path in leak_targets:
        check(f"no /Users/ path leak in {path.relative_to(ROOT)}",
              "/Users/" not in path.read_text(encoding="utf-8", errors="replace"))

    # --- strict CSP + inline handlers + dangerous schemes + fragments ---
    for name, p in parsed.items():
        content, dirs = csp_directives(p)
        check(f"{name}: CSP meta tag present", content is not None)
        script_src = dirs.get("script-src", [])
        check(f"{name}: CSP script-src present", bool(script_src))
        check(f"{name}: CSP script-src has no 'unsafe-inline'",
              "'unsafe-inline'" not in script_src, " ".join(script_src))
        check(f"{name}: CSP script-src has no ''sha256 double-quoted token",
              not any(t.startswith("''") for t in script_src))
        blocks = inline_script_blocks(texts[name])
        expected = {sha256_b64(b) for b in blocks}
        listed = {t for t in script_src if t.startswith("'sha256-")}
        check(f"{name}: every inline <script> SHA-256 matches CSP list",
              expected == listed,
              f"blocks={sorted(expected)} csp={sorted(listed)}")
        check(f"{name}: zero inline on*= event handler attributes",
              not p.on_attrs, ", ".join(f"{t} {a}" for t, a in p.on_attrs[:3]))
        dangerous = [(t, a, v) for (t, a, v) in p.assets
                     if re.match(r"\s*(javascript|vbscript)\s*:", v, re.IGNORECASE)]
        check(f"{name}: zero javascript:/vbscript: href/src", not dangerous,
              ", ".join(str(d) for d in dangerous[:3]))

    # fragment resolution (same-file and cross-page within site/)
    by_basename = {"index.html": parsed["index.html"], "midnight-shootout.html": parsed["midnight-shootout.html"]}
    for name, p in parsed.items():
        bad = []
        for (_t, _a, v) in p.assets:
            if "#" not in v:
                continue
            path_part, frag = v.split("#", 1)
            if not frag or re.match(r"https?://", v):
                continue
            target = by_basename.get(Path(path_part.split("?")[0]).name or name, p) \
                if path_part else p
            if target is not p and path_part and not (SITE / Path(path_part).name).is_file():
                continue
            if frag not in target.ids:
                bad.append(v)
        check(f"{name}: every internal #fragment resolves to an existing id",
              not bad, ", ".join(bad[:5]))

    # --- favicon.svg XML safety ---
    try:
        tree = ET.parse(favicon_path)
        root_el = tree.getroot()
        bad_tags, bad_attrs, bad_refs = [], [], []
        for el in root_el.iter():
            local = el.tag.rsplit("}", 1)[-1].lower()
            if local == "script":
                bad_tags.append(local)
            for k, v in el.attrib.items():
                kl = k.rsplit("}", 1)[-1].lower()
                if kl.startswith("on") and len(kl) > 2:
                    bad_attrs.append(kl)
                if re.search(r"https?://", v):
                    bad_refs.append(v)
            if el.text and re.search(r"https?://", el.text):
                bad_refs.append(el.text.strip()[:60])
        check("favicon.svg: zero <script> tags", not bad_tags)
        check("favicon.svg: zero on* attributes", not bad_attrs, ", ".join(bad_attrs))
        check("favicon.svg: zero external http(s):// references", not bad_refs,
              ", ".join(bad_refs[:3]))
    except ET.ParseError as e:
        check("favicon.svg parses as XML", False, str(e))

    # --- node --check + link hygiene (original checks retained) ---
    node = shutil.which("node")
    check("node available for --check", node is not None)
    if node:
        for name, p in parsed.items():
            for i, body in enumerate(p.scripts):
                if not body.strip():
                    continue
                with tempfile.NamedTemporaryFile("w", suffix=".js", delete=False) as f:
                    f.write(body)
                    tmp = f.name
                r = subprocess.run([node, "--check", tmp], capture_output=True, text=True)
                check(f"{name} script block {i} passes node --check", r.returncode == 0,
                      r.stderr.strip().splitlines()[-1] if r.stderr.strip() else "")
                Path(tmp).unlink(missing_ok=True)

    for name, p in parsed.items():
        bad_rel = [a.get("href", "?") for a in p.anchors
                   if a.get("target") == "_blank"
                   and not {"noopener", "noreferrer"} <= set((a.get("rel") or "").split())]
        check(f"{name}: every target=_blank link has rel=noopener noreferrer", not bad_rel,
              ", ".join(bad_rel[:3]))
        canonical = {href for href, rel in p.links if rel == "canonical"}
        cdn = [f"{t} {a}={v}" for (t, a, v) in p.assets
               if t in ("script", "link") and re.match(r"https?://", v)
               and v not in canonical]
        check(f"{name}: zero external CDN <script>/<link> deps", not cdn, ", ".join(cdn[:3]))
        missing = []
        for (_t, _a, v) in p.assets:
            if re.match(r"(https?://|data:|mailto:|javascript:|vbscript:|turbo://|#)", v):
                continue
            rel = v.split("#", 1)[0].split("?", 1)[0]
            if rel and not (SITE / rel).exists():
                missing.append(v)
        check(f"{name}: all local href/src assets exist in site/", not missing,
              ", ".join(missing[:3]))

    # --- social share metadata + og-image.png ---
    meta_keys = {(m.get("property") or m.get("name") or "") for m in parsed["index.html"].metas}
    check("index: canonical + OpenGraph + Twitter Card metadata present",
          "https://cabol.dev/" in {href for href, rel in parsed["index.html"].links if rel == "canonical"}
          and {"og:type", "og:site_name", "og:url", "og:title", "og:description",
               "og:image", "og:image:type", "og:image:width", "og:image:height",
               "og:image:alt", "twitter:card", "twitter:site", "twitter:creator",
               "twitter:title", "twitter:description", "twitter:image",
               "twitter:image:alt"} <= meta_keys)
    og_path = SITE / "og-image.png"
    og_ok, og_detail = False, "missing"
    if og_path.is_file():
        head = og_path.read_bytes()[:24]
        if head[:8] == b"\x89PNG\r\n\x1a\n" and len(head) == 24:
            w, h = struct.unpack(">II", head[16:24])
            og_ok = (w, h) == (1200, 630) and og_path.stat().st_size < 300_000
            og_detail = f"{w}x{h}, {og_path.stat().st_size} bytes"
        else:
            og_detail = "bad PNG signature"
    check("og-image.png is a 1200x630 PNG under 300KB", og_ok, og_detail)

    # --- Blaster count ---
    blaster = json.loads((ROOT / "lode/BLASTER_STATUS.json").read_text(encoding="utf-8"))
    closed, corpus = blaster["productClosedCount"], blaster["corpusSize"]
    frac = f"{closed}/{corpus}"
    m_blaster = re.search(r"data-blaster-closed>([^<]+)<", index)
    check(f"Blaster fraction {frac} (data-blaster-closed) matches BLASTER_STATUS.json",
          bool(m_blaster) and m_blaster.group(1).strip() == frac,
          m_blaster.group(1) if m_blaster else "missing")
    check(f"Invariant0 count {corpus * 5} (24 x 5) in index", f"{corpus * 5}/120" in index or f"{corpus * 5}" in index)

    # --- wave4e: COMPARISON.md vs embedded WAVE4E JSON + visible headlines ---
    wave4e_text = (ROOT / "comparison/v3-bench/results/wave4e/COMPARISON.md").read_text(encoding="utf-8")
    rows = parse_wave4e(wave4e_text)
    check("wave4e COMPARISON.md ranking rows parsed", len(rows) >= 68, str(len(rows)))
    unc_winner = {}
    for contract in ("auction", "vesting", "escrow", "minting"):
        cand = [(k, v) for k, v in rows.items() if k[0] == contract and k[1] == "O3-unchecked"]
        unc_winner[contract] = min(cand, key=lambda kv: kv[1]["rank"]) if cand else None
    check("wave4e --unchecked #1 per contract derived", all(unc_winner.values()))

    m_wave = re.search(r"const WAVE4E = (\{.*?\});\n  const keyOf", index, re.DOTALL)
    check("embedded WAVE4E JSON present in index", m_wave is not None)
    if m_wave:
        try:
            wave = json.loads(m_wave.group(1))
            ok, detail = True, ""
            seen = set()
            for contract, lst in wave.items():
                for r in lst:
                    key = (contract, r["level"], r["id"])
                    seen.add(key)
                    ref = rows.get(key)
                    if not ref or any(ref[f] != r[f] for f in ("flat", "cpu", "mem", "fee")):
                        ok, detail = False, f"{key} vs {ref}"
            non_o1 = {k for k in rows if k[1] != "O1"}
            check("embedded WAVE4E JSON matches COMPARISON.md (all non-O1 rows, exact)",
                  ok and seen == non_o1, detail or f"seen={len(seen)} non_o1={len(non_o1)}")
            for contract, (key, win) in unc_winner.items():
                entry = wave[contract][0] if wave.get(contract) else {}
                check(f"WAVE4E {contract} #1 unchecked is {win and key[2]} fee {win and win['fee']}",
                      entry.get("id") == key[2] and entry.get("fee") == win["fee"]
                      and entry.get("level") == "O3-unchecked")
        except Exception as e:  # noqa: BLE001
            check("embedded WAVE4E JSON parses and matches", False, str(e))

    # visible dek headline + cover badge must agree with COMPARISON winners
    for contract, (key, win) in unc_winner.items():
        label = contract.capitalize() if contract != "minting" else "Minting"
        pat = re.escape(label) + r" \(([A-Za-z]+) ([\d,]+) ℓ\)"
        mm = re.search(pat, index)
        expect_name = DISPLAY[key[2]]
        expect_fee = f"{win['fee']:,}"
        check(f"visible headline {label} = {expect_name} {expect_fee} ℓ (wave4e unchecked #1)",
              bool(mm) and mm.group(1) == expect_name and mm.group(2) == expect_fee,
              mm.group(0) if mm else "missing")
    badge = re.search(r'cover-burst.*?<span class="big">([\d,]+)</span>\s*(?:<small>)?auction fee · ([A-Za-z]+)', index, re.DOTALL)
    akey, awin = unc_winner["auction"]
    check("cover badge matches wave4e Auction unchecked #1",
          bool(badge) and badge.group(1) == f"{awin['fee']:,}"
          and badge.group(2) == DISPLAY[akey[2]],
          badge.group(0)[:80] if badge else "missing")
    check("no stale cover badge 59,092 in index", "59,092" not in index)
    check("no obsolete <big> in index", "<big" not in index)
    check("headlines derived from ranked rows (derivedHeadline, no static HL)",
          "derivedHeadline" in index and "const HL" not in index and "HL[S.mode]" not in index)
    for stale in ("#1 AdaBasic · #2 CardaLog", "Karda 15,744", "14968"):
        check(f"no stale headline fragment {stale!r}", stale not in index)

    # --- midnight: embedded DATA vs manifest.json + COMPARISON.md ---
    midnight_text = (ROOT / "comparison/midnight-bench/COMPARISON.md").read_text(encoding="utf-8")
    manifest = json.loads((ROOT / "comparison/midnight-bench/manifest.json").read_text(encoding="utf-8"))
    compact_ver = (manifest.get("tools") or {}).get("compactc", {}).get("version")
    check("compactc version in manifest + midnight COMPARISON.md + index + shootout",
          bool(compact_ver) and compact_ver in midnight_text
          and compact_ver in index and compact_ver in shootout,
          str(compact_ver))
    m_data = re.search(r"const DATA = (\{.*?\});\nconst LANG_LABELS", shootout, re.DOTALL)
    check("midnight embedded DATA JSON present", m_data is not None)
    if m_data:
        try:
            data = json.loads(m_data.group(1).replace("<\\/", "</"))
            check("midnight embedded manifest matches manifest.json (path-relativized)",
                  data.get("manifest") == relativize_paths(manifest))
            # bundleBytes per measured cell vs COMPARISON.md measured-cells table
            ok, detail = True, ""
            cell_rows = re.findall(
                r"\|\s*(\d\d-[a-z-]+)\s*\|\s*([a-z]+)\s*\|\s*compiled_bundle\s*\|"
                r"[^\|]+\|[^\|]+\|\s*(\d+)\s*\|", midnight_text)
            check("midnight COMPARISON.md measured cells parsed", len(cell_rows) >= 20,
                  str(len(cell_rows)))
            for wload, lang, bbytes in cell_rows:
                got = (((data.get("cells") or {}).get(wload) or {}).get(lang) or {}).get("bundleBytes")
                if got != int(bbytes):
                    ok, detail = False, f"{wload}/{lang}: embedded={got} comparison={bbytes}"
                    break
            check("midnight embedded bundleBytes match COMPARISON.md measured cells", ok, detail)
        except Exception as e:  # noqa: BLE001
            check("midnight embedded DATA parses and matches manifest/COMPARISON", False, str(e))

    check("midnight-shootout.html linked from index", "./midnight-shootout.html" in index)
    check("-12.2% generated execution-code copy elimination in index", "12.2%" in index)

    # --- accessibility / honesty regression checks (findings 2,5,6,7,8,9,10,11,12) ---
    check("cab selected tab contrast rule present",
          '.cab .tab[aria-selected="true"] { color: var(--acc-ink); }' in index)
    check("chip/go/status focus-visible outlines restored",
          ".chip:focus-visible" in index and ".go:focus-visible" in index
          and ".tb-status button:focus-visible" in index)
    check("skip link revealed on focus",
          ".sr:focus" in index and "clip-path:none" in index and "width:auto" in index)
    check("tabs sync in place with roving tabindex (syncTablist)",
          "syncTablist" in index and "b.tabIndex = on ? 0 : -1" in index
          and 'aria-controls="lstPanel"' in index)
    check("editor allows Shift+Tab out and Escape release with hint",
          "e.key === 'Tab' && e.shiftKey" in index and "ta.blur()" in index
          and "Shift+Tab moves out" in index)
    check("toolbar role (not menubar) in Turbo menu",
          'role="toolbar"' in index and 'role="menubar"' not in index)
    check("builtin label is 200/200 frontend parity cells across 40 builtins and five languages",
          "200/200 frontend parity cells across 40 builtins and five languages" in index)
    check("simulation / pinned benchmark replay labelling present",
          "pinned benchmark replay" in index and "simulation" in index.lower())
    check("no unqualified ACCEPT status on edited source",
          "status(`ACCEPT ·" not in index)
    check("simulated bridge attachment labelled as simulation",
          "not a real attachment" in index or "not a real native attachment" in index)
    check("midnight control groups role=group + aria-label (static)",
          shootout.count('role="group"') >= 4 and 'aria-label="Metric"' in shootout)
    check("midnight buttons preserved with aria-pressed (builtRows)",
          "builtRows" in shootout and 'setAttribute("aria-pressed"' in shootout)
    check("midnight mobile chart stacking @media 560px present",
          "@media (max-width: 560px)" in shootout and "grid-template-columns: 1fr" in shootout)
    check("midnight esc() escapes quotes and options use new Option()",
          "&quot;" in shootout and "&#39;" in shootout and "new Option(" in shootout)
    check("midnight generator preserves hardening (CSP hash + builtRows template)",
          "builtRows" in (ROOT / "scripts/gen_midnight_shootout.py").read_text(encoding="utf-8"))

    state = (ROOT / "lode/STATE.md").read_text(encoding="utf-8")
    check("Top-30 30/30 + 300/300 in index and STATE.md",
          "30/30" in index and "300/300" in index and "30/30" in state and "300/300" in state)
    check("v0.9.1 in index", "v0.9.1" in index)
    check("no stale v0.8.0 in index", "v0.8.0" not in index)
    check("no stale v0.7.0 in index", "v0.7.0" not in index)
    check("7-Language Polyglot Hydra DOOM (native uplcc PureDOOM) in index",
          "Hydra DOOM" in index and "PureDOOM" in index and "171.86 FPS" in index and "270.45 FPS" in index)
    check("thirteen-language family (CardaQL .upql + uplC .upc + SPADA .ada + Forthano .4th "
          "+ LamAda .lama + LinAda .lina + AdaTalk .atalk + Obj-uplC .m) in index",
          "CardaQL" in index and ".upql" in index
          and "uplC" in index and ".upc" in index
          and "Forthano" in index and ".4th" in index
          and "LamAda" in index and ".lama" in index
          and "LinAda" in index and ".lina" in index
          and "AdaTalk" in index and ".atalk" in index
          and "Obj-uplC" in index and "<b>.m</b>" in index)
    check("13 Languages meta titles (no stale 12/Twelve or 8/Eight language claims)",
          "13 Languages Compiled" in index and "Thirteen languages" in index
          and "12 Languages Compiled" not in index and "Twelve languages" not in index
          and "8 Languages" not in index and "Eight languages" not in index
          and "all thirteen" in index and "13 Turbo editions" in index
          and "13 of 13" in index)
    check("all thirteen are full interactive LANGS entries (13 floppies, Turbo editions, all-thirteen tools)",
          all(f"{{ id: '{lid}'" in index for lid in
              ("cabol", "pascard", "adabasic", "cardalog", "karda", "uplc", "cardaql", "spada",
               "forthano", "lamada", "linada", "adatalk", "objuplc"))
          and "{ id: 'objuplc', name: 'Obj-uplC', edition: 'TurboObjUplC', ext: '.m', cli: 'objuplc'" in index
          and "accent: '#ff4d6d'" in index
          and all(e in index for e in ("'TurboUplC'", "'TurboCardaQL'", "'TurboSPADA'",
                                       "'TurboForthano'", "'TurboLamAda'",
                                       "'TurboLinAda'", "'TurboAdaTalk'", "'TurboObjUplC'"))
          and "same verbs in all thirteen" in index
          and "one Language Server for all thirteen languages" in index
          and "https://turbo.cabol.dev/?lang=cabol" in index)
    check("Turbo deep links built per language (?lang=<id>&contract=<workload>)",
          "const TURBO_BASE = 'https://turbo.cabol.dev/';" in index
          and "new URLSearchParams({ lang: S.lang, contract: S.workload })" in index)
    fl_line = next((ln for ln in index.splitlines() if "const FL_POS" in ln), "")
    fl_pos = [[int(a) for a in m_ignored] for m_ignored in
              re.findall(r"\[(\d+), (\d+), (-?\d+)\]", fl_line)]
    def _floppy_overlap():
        # 136x150px disks: pairwise AABB disjoint (7px hard shadow rides below/right, as in the 12-disk fan)
        rects = [(x, y, x + 136, y + 150) for x, y, _r in fl_pos]
        for i in range(len(rects)):
            for j in range(i + 1, len(rects)):
                a, b = rects[i], rects[j]
                if a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]:
                    return f"{a} overlaps {b}"
        return ""
    check("FL_POS fans out 13 floppies with zero overlap",
          len(fl_pos) == 13 and not _floppy_overlap(), fl_line.strip()[:120] + _floppy_overlap())
    check("highlighters + diagnostics for Forthano/LamAda/LinAda/AdaTalk/Obj-uplC",
          all(f"{lid}: [" in index for lid in ("forthano", "lamada", "linada", "adatalk", "objuplc"))
          and all(f"lang === '{lid}'" in index for lid in ("forthano", "lamada", "linada", "adatalk", "objuplc"))
          and all(k in index for k in ("@validator", "@implementation", "@end", "@record",
                                       "@variant", "@opaque", "@params", "@encode", "@decode",
                                       "require", "switch", "case"))
          and "KW.objuplc" in index and "objuplc: words(" in index)
    check("no local-machine paths or LAN addresses in index",
          "/Users/" not in index and "192.168." not in index
          and "angerman/Projects" not in index)
    check("SPADA (.ada) promoted with measured proof-erasure savings",
          "SPADA" in index and ".ada" in index
          and "vesting −27.8% CPU" in index and "escrow −32.3% CPU" in index
          and "treasury_split −24.5% CPU" in index and "payout_invariants −29.9% CPU" in index)
    # --- new-language snippets: verbatim vs examples/ + real compilation ---
    # Embedded CABOL_SNIPPETS must be byte-identical to the verified example
    # contracts, and every one must compile through the real browser engine
    # (_build/.../cabol_browser_worker.bc.js), mint_policy included: the
    # digestif SHA-256/SHA-224 stubs in src/wasm/browser_stubs.js now
    # implement the real compression function, so no native fallback.
    NEW_SNIPPET_FILES = {
        "forthano": {"vesting": "vesting.4th", "escrow": "escrow.4th",
                     "minting": "mint_policy.4th", "treasury_split": "treasury_split.4th"},
        "lamada": {"vesting": "vesting.lama", "escrow": "escrow.lama",
                   "minting": "mint_policy.lama", "treasury_split": "treasury_split.lama"},
        "linada": {"vesting": "vesting.lina", "escrow": "escrow.lina",
                   "minting": "mint_policy.lina", "treasury_split": "treasury_split.lina"},
        "adatalk": {"vesting": "vesting.atalk", "escrow": "escrow.atalk",
                    "minting": "mint_policy.atalk", "treasury_split": "treasury_split.atalk"},
        "objuplc": {"vesting": "vesting.m", "escrow": "escrow.m",
                    "minting": "mint_policy.m", "treasury_split": "treasury_split.m",
                    "auction": "auction.m"},
    }
    m_snip = re.search(r"const CABOL_SNIPPETS = (\{.*?\n\});", index, re.DOTALL)
    snips = {}
    if m_snip:
        try:
            snips = json.loads(m_snip.group(1))
        except Exception:  # noqa: BLE001
            snips = {}
    verbatim_bad = ""
    for lang, wmap in NEW_SNIPPET_FILES.items():
        for wl, fname in wmap.items():
            emb = (snips.get(wl) or {}).get(lang)
            exdir = "obj_uplc" if lang == "objuplc" else lang
            real = (ROOT / "examples" / exdir / fname).read_text(encoding="utf-8")
            if emb != real:
                verbatim_bad = f"{lang}/{wl}"
                break
    check("embedded Forthano/LamAda/LinAda/AdaTalk/Obj-uplC snippets verbatim vs examples/",
          bool(snips) and not verbatim_bad, verbatim_bad)

    # --- 13-language measured coverage: every family language has checked
    # vesting+escrow+minting metrics (wave4e O3 rows for the original five,
    # measured SHOOTOUT rows for the seven later languages), and the four
    # newest plus SPADA also carry treasury_split. Zero missing languages. ---
    m_shoot = re.search(r"const SHOOTOUT = (\{.*?\n  \});", index, re.DOTALL)
    shoot_block = m_shoot.group(1) if m_shoot else ""
    def shoot_row(lang, wl):
        lm = re.search(rf"\b{lang}: \{{(.*?)\n    \}}", shoot_block, re.DOTALL)
        if not lm:
            return None
        rm = re.search(rf"{wl}:\s*\{{([^}}]*)\}}", lm.group(1))
        if not rm:
            return None
        vals = dict(re.findall(r"(fee|cpu|mem|bytes):\s*(\d+)", rm.group(1)))
        return vals if set(vals) == {"fee", "cpu", "mem", "bytes"} else None
    shoot_langs = ("uplc", "cardaql", "spada", "forthano", "lamada", "linada", "adatalk", "objuplc")
    missing = [f"{l}/{w}" for l in shoot_langs for w in ("vesting", "escrow", "minting")
               if not shoot_row(l, w)]
    check("SHOOTOUT checked vesting+escrow+minting measured for all 8 later languages",
          bool(shoot_block) and not missing, ", ".join(missing[:6]))
    missing_t = [f"{l}/treasury_split" for l in ("spada", "forthano", "lamada", "linada", "adatalk", "objuplc")
                 if not shoot_row(l, "treasury_split")]
    check("SHOOTOUT treasury_split measured for SPADA + Forthano/LamAda/LinAda/AdaTalk/Obj-uplC",
          not missing_t, ", ".join(missing_t))
    check("SHOOTOUT provenance names all measured CLIs",
          "uplcc/cardaql/spada/forthano/lamada/linada/adatalk/objuplc compile -O3" in index)
    obj_expect = {
        "vesting": ({"fee": "13030", "cpu": "4597493", "mem": "24867", "bytes": "252"},
                    {"fee": "9447", "cpu": "5459948", "mem": "18116", "bytes": "178"}),
        "escrow": ({"fee": "20089", "cpu": "7923949", "mem": "38567", "bytes": "387"},
                   {"fee": "15237", "cpu": "8036313", "mem": "29839", "bytes": "288"}),
        "minting": ({"fee": "14854", "cpu": "5210281", "mem": "27488", "bytes": "287"},
                    {"fee": "12357", "cpu": "6656003", "mem": "22066", "bytes": "237"}),
        "treasury_split": ({"fee": "28637", "cpu": "9103330", "mem": "42640", "bytes": "574"},
                           {"fee": "19100", "cpu": "8194451", "mem": "29476", "bytes": "376"}),
        "auction": ({"fee": "91443", "cpu": "23187473", "mem": "88659", "bytes": "1918"},
                    {"fee": "69932", "cpu": "19404620", "mem": "65244", "bytes": "1466"}),
    }
    obj_bad = ""
    lm = re.search(r"\bobjuplc: \{(.*?)\n    \}", shoot_block, re.DOTALL)
    for wl, (want_c, want_u) in obj_expect.items():
        rm = re.search(
            rf"{wl}: \{{ fee: (\d+), cpu: (\d+), mem: (\d+), bytes: (\d+), "
            rf"unchecked: \{{ fee: (\d+), cpu: (\d+), mem: (\d+), bytes: (\d+) \}} \}}",
            lm.group(1)) if lm else None
        if not rm:
            obj_bad = f"objuplc/{wl}: row not parsed"
            break
        keys = ("fee", "cpu", "mem", "bytes")
        got = dict(zip(keys, rm.groups()[:4]))
        got_u = dict(zip(keys, rm.groups()[4:]))
        if got != want_c or got_u != want_u:
            obj_bad = f"objuplc/{wl}: checked={got} unchecked={got_u}"
            break
    check("SHOOTOUT Obj-uplC checked+unchecked rows match measured pluc 0.2.0 -O3 values (13x5)",
          not obj_bad, obj_bad)
    check("13-language checked table + capability matrix rendered in index",
          'id="langTable"' in index and "Thirteen-language capability matrix" in index
          and "13 of 13" in index and "All 65 cells (13 languages × 5 contracts)" in index)
    stale8 = re.compile(r"\b8 languages\b|\beight languages\b|\bhas eight\b", re.IGNORECASE)
    check("zero stale 8/eight-language claims in index + midnight-shootout",
          not stale8.search(index) and not stale8.search(shootout)
          and not stale8.search((ROOT / "scripts/gen_midnight_shootout.py").read_text(encoding="utf-8")))
    check("midnight page states thirteen-language family, thirteen targeting Midnight",
          "has thirteen languages" in shootout and "13 languages compiled to Cardano UPLC" in shootout and "13 of 13" in shootout)

    bundle_candidates = [ROOT / "_build/browser/src/wasm/cabol_browser_worker.bc.js",
                         ROOT / "_build/default/src/wasm/cabol_browser_worker.bc.js"]
    bundle = next((b for b in bundle_candidates if b.is_file()), None)
    compile_bad = ""
    if bundle is not None and node:
        probe = (
            "import {createRequire} from 'node:module';\n"
            "import {readFileSync} from 'node:fs';\n"
            f"const bundle = {json.dumps(str(bundle))};\n"
            "const req = createRequire(import.meta.url); req(bundle);\n"
            "const e = globalThis.CabolWasmEngine;\n"
            "const snips = JSON.parse(readFileSync(process.argv[2], 'utf8'));\n"
            "const out = [];\n"
            "for (const [lang, wl] of JSON.parse(process.argv[3])) {\n"
            "  const r = e.compile(lang, snips[wl][lang], {optLevel: 3, unchecked: false});\n"
            "  const ok = r.ok === true && typeof r.uplc === 'string' && r.uplc.startsWith('(program');\n"
            "  out.push({lang, wl, ok, err: ok ? '' : JSON.stringify(r.diagnostics ?? r.error ?? r)});\n"
            "}\n"
            "console.log(JSON.stringify(out));\n"
        )
        pairs = [(lang, wl) for lang, wmap in NEW_SNIPPET_FILES.items() for wl in wmap]
        with tempfile.TemporaryDirectory() as td:
            snip_path = Path(td) / "snips.json"
            snip_path.write_text(json.dumps(
                {wl: {lang: (snips.get(wl) or {}).get(lang, "")
                      for lang in NEW_SNIPPET_FILES}
                 for wl in ("vesting", "escrow", "minting", "treasury_split", "auction")}),
                encoding="utf-8")
            probe_path = Path(td) / "probe.mjs"
            probe_path.write_text(probe, encoding="utf-8")
            r = subprocess.run([node, str(probe_path), str(snip_path), json.dumps(pairs)],
                               capture_output=True, text=True)
        results = []
        if r.returncode == 0:
            try:
                results = json.loads(r.stdout.strip().splitlines()[-1])
            except Exception:  # noqa: BLE001
                results = []
        if len(results) != len(pairs):
            compile_bad = f"engine probe failed: {r.stderr.strip()[:200]}"
        for res in results:
            if res["ok"]:
                continue
            compile_bad = f"{res['lang']}/{res['wl']}: {res['err'][:200]}"
            break
    else:
        compile_bad = "browser bundle or node unavailable to verify snippet compilation"
    check("all 21 new-language snippets compile through the browser engine",
          not compile_bad and bool(snips), compile_bad)

    check("uplcrane C FFI native-JIT target in index", "uplcrane" in index)
    check("turbo.cabol.dev launch links in index", "https://turbo.cabol.dev/" in index)
    check("kalxas.rest (official endpoint) in index, no kalxas.dev typo",
          "kalxas.rest" in index and "kalxas.dev" not in index)
    # Active deployment is static Workers Assets: wrangler configs carry no
    # Worker script entry, so site/deploy/_headers.shared (staged to
    # _headers by build_deploy.sh) is the live security-headers surface.
    deploy_dir = ROOT / "site" / "deploy"
    headers_shared = (deploy_dir / "_headers.shared").read_text(encoding="utf-8")
    headers_global = headers_shared.split("\n/")[0]
    check("deploy _headers: CSP + nosniff + HSTS + DENY present",
          all(s in headers_global for s in (
              "Content-Security-Policy:", "default-src 'self'",
              "object-src 'none'", "frame-ancestors 'none'",
              "X-Content-Type-Options: nosniff",
              "Strict-Transport-Security: max-age=31536000",
              "X-Frame-Options: DENY")))
    wranglers_ok = True
    for wname in ("wrangler.jsonc", "wrangler.turbo.jsonc"):
        wtext = (deploy_dir / wname).read_text(encoding="utf-8")
        wcfg = json.loads(re.sub(r"//.*$", "", wtext, flags=re.M))
        wranglers_ok &= ("main" not in wcfg
                         and bool(wcfg.get("assets", {}).get("directory"))
                         and "BASIC_AUTH" not in wtext
                         and "WWW-Authenticate" not in wtext)
    check("deploy wrangler configs are static-only (no worker, no Basic Auth)",
          wranglers_ok)
    check("deploy build stages _headers.shared as _headers",
          "_headers.shared" in (deploy_dir / "build_deploy.sh").read_text(encoding="utf-8"))
    check("no working-command claim for non-existent cabol.dev/install.sh",
          "curl -fsSL https://cabol.dev/install.sh | sh" not in index)
    check("cross-nav links to uplc.dev / doom.uplc.dev / play.doom.uplc.dev in index",
          all(u in index for u in ("https://uplc.dev/", "https://doom.uplc.dev/",
                                   "https://play.doom.uplc.dev/")))
    shootout_keys = {(m.get("property") or m.get("name") or "") for m in parsed["midnight-shootout.html"].metas}
    check("midnight-shootout: canonical + OpenGraph + Twitter Card metadata present",
          "https://cabol.dev/midnight-shootout.html" in {href for href, rel in parsed["midnight-shootout.html"].links if rel == "canonical"}
          and {"og:type", "og:url", "og:title", "og:description", "og:image",
               "twitter:card", "twitter:title", "twitter:description", "twitter:image"} <= shootout_keys)
    check("midnight-shootout: retitled as 9 compilers (5 CABOL + compactc + 3 reference)",
          "9 compilers" in shootout and "9-language" not in shootout
          and "Nine languages" not in shootout and "9 languages" not in shootout)
    check("index: shootout link text says 9-compiler, not 9-language",
          "9-language" not in index and "9-compiler" in index)

    print(f"\n{'ALL CHECKS PASSED' if not failures else str(len(failures)) + ' failure(s)'}")
    return 0 if not failures else 1


if __name__ == "__main__":
    sys.exit(main())



