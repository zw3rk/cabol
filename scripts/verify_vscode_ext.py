#!/usr/bin/env python3
"""Validate the CABOL VS Code extension manifest and sources for 0.9.2.

Checks editors/vscode/package.json (version 0.9.2, main entry, all thirteen
languages, Midnight commands/views, LSP/DAP settings and contributes,
menus, grammars and language-configuration files present and valid JSON),
runs `tsc --noEmit`, and -- with --build-vsix -- packages a .vsix into
dist/ (via `vsce` when installed, otherwise a Python-standard VSIX
OpenPackaging zip) and verifies the archive entries.

Usage: python3 scripts/verify_vscode_ext.py [--build-vsix] [--out-dir DIR]
                                             [--skip-tsc] [--help]
Exit code 0 means every checked property holds.
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import zipfile

EXPECTED_VERSION = "0.9.2"
LANGUAGES = {
    "cabol": ".cabol",
    "pascard": ".pascard",
    "adabasic": ".abas",
    "cardalog": ".clog",
    "karda": ".karda",
    "cardaql": ".upql",
    "uplc-c": ".upc",
    "spada": ".ada",
    "forthano": ".4th",
    "lamada": ".lama",
    "linada": ".lina",
    "adatalk": ".atalk",
    "obj-uplc": ".m",
}
MIDNIGHT_COMMANDS = {"cabol.showGeneratedMidnight", "cabol.showGeneratedMidnightArtifact"}
REQUIRED_COMMANDS = MIDNIGHT_COMMANDS | {"cabol.showOutput", "cabol.showGeneratedUplc"}
REQUIRED_SETTINGS = {
    "cabol.server.path",
    "cabol.dap.path",
    "cabol.trace.server",
    "cabol.midnightView.sourceToMidnightSync",
    "cabol.uplcView.sourceToUplcSync",
}
FAILURES = []


def check(cond, label):
    print(f"{'ok' if cond else 'FAIL'}: {label}")
    if not cond:
        FAILURES.append(label)
    return cond


def load_json(path, label):
    try:
        with open(path, encoding="utf-8") as fh:
            return json.load(fh)
    except Exception as exc:  # noqa: BLE001 - report as a check failure
        check(False, f"{label} is valid JSON ({path}: {exc})")
        return None


def validate_manifest(ext_dir):
    repo = os.path.dirname(os.path.dirname(os.path.abspath(ext_dir)))
    pkg_path = os.path.join(ext_dir, "package.json")
    pkg = load_json(pkg_path, "package.json")
    if pkg is None:
        return None
    check(pkg.get("version") == EXPECTED_VERSION, f"package.json version == {EXPECTED_VERSION} (got {pkg.get('version')!r})")
    check(pkg.get("main") == "./out/extension.js", f"main entry is ./out/extension.js (got {pkg.get('main')!r})")
    check(os.path.isfile(os.path.join(ext_dir, "src", "extension.ts")), "src/extension.ts present")
    check(os.path.isfile(os.path.join(ext_dir, "src", "midnightView.ts")), "src/midnightView.ts present (Midnight view)")
    contributes = pkg.get("contributes", {})

    langs = {lang.get("id"): lang for lang in contributes.get("languages", [])}
    for lang_id, ext in LANGUAGES.items():
        entry = langs.get(lang_id)
        check(entry is not None, f"language {lang_id!r} contributed")
        if entry:
            if lang_id == "obj-uplc":
                # .m is firstLine-only: registering the extension would
                # hijack stock Objective-C/MATLAB .m files (VS Code ORs
                # extensions with firstLine on collision).
                check(ext not in entry.get("extensions", []),
                      "obj-uplc does not register .m extension (firstLine only)")
                first = entry.get("firstLine", "")
                check(bool(first), "obj-uplc registers a firstLine matcher")
                examples = sorted(
                    os.path.join(repo, "examples", "obj_uplc", n)
                    for n in os.listdir(os.path.join(repo, "examples", "obj_uplc"))
                    if n.endswith(".m"))
                examples.append(os.path.join(
                    repo, "examples", "hydra_doom", "payout_invariants.m"))
                for ex in examples:
                    with open(ex, encoding="utf-8") as fh:
                        first_line = fh.readline().rstrip("\n")
                    check(re.search(first, first_line) is not None,
                          f"obj-uplc firstLine matches {os.path.relpath(ex, repo)} line 1")
            else:
                check(ext in entry.get("extensions", []), f"{lang_id} registers {ext}")
            cfg = entry.get("configuration", "")
            cfg_path = os.path.join(ext_dir, cfg.lstrip("./"))
            check(cfg_path != ext_dir and os.path.isfile(cfg_path), f"{lang_id} language-configuration present ({cfg or 'none'})")
            if os.path.isfile(cfg_path):
                load_json(cfg_path, f"{lang_id} language-configuration")
    grammars = {g.get("language"): g for g in contributes.get("grammars", [])}
    for lang_id in LANGUAGES:
        entry = grammars.get(lang_id)
        check(entry is not None, f"grammar for {lang_id!r} contributed")
        if entry:
            gpath = os.path.join(ext_dir, entry.get("path", "").lstrip("./"))
            check(os.path.isfile(gpath), f"{lang_id} grammar file present ({entry.get('path')})")
            if os.path.isfile(gpath):
                load_json(gpath, f"{lang_id} grammar")

    commands = {c.get("command") for c in contributes.get("commands", [])}
    for cmd in sorted(REQUIRED_COMMANDS):
        check(cmd in commands, f"command {cmd!r} contributed")
    for surface in ("editor/title", "commandPalette"):
        menu_cmds = {m.get("command") for m in contributes.get("menus", {}).get(surface, [])}
        for cmd in sorted(MIDNIGHT_COMMANDS):
            check(cmd in menu_cmds, f"Midnight command {cmd!r} in menus.{surface}")

    props = contributes.get("configuration", {}).get("properties", {})
    for setting in sorted(REQUIRED_SETTINGS):
        check(setting in props, f"setting {setting!r} contributed (LSP/DAP/Midnight)")

    debuggers = contributes.get("debuggers", [])
    check(any(d.get("type") == "cabol" for d in debuggers), "DAP debugger type 'cabol' contributed")
    for d in debuggers:
        if d.get("type") == "cabol":
            langs_d = set(d.get("languages", []))
            check(langs_d == set(LANGUAGES), f"DAP covers all thirteen languages (got {sorted(langs_d)})")
    bps = contributes.get("breakpoints", [])
    check(any(set(b.get("languages", [])) == set(LANGUAGES) for b in bps), "breakpoints cover all thirteen languages")
    return pkg


def find_tsc(ext_dir):
    local = os.path.join(ext_dir, "node_modules", ".bin", "tsc")
    if os.path.isfile(local):
        return local
    return shutil.which("tsc")


def run_tsc(ext_dir, emit=False):
    tsc = find_tsc(ext_dir)
    if not tsc:
        check(False, "tsc available (editors/vscode/node_modules/.bin/tsc missing; run npm install)")
        return False
    args = [tsc, "--noEmit"] if not emit else [tsc, "-p", "./"]
    proc = subprocess.run(args, cwd=ext_dir, capture_output=True, text=True, timeout=300)
    label = "tsc compile" if emit else "tsc --noEmit"
    check(proc.returncode == 0, f"{label} passes cleanly")
    if proc.returncode != 0:
        print(proc.stdout[-4000:] + proc.stderr[-4000:])
    return proc.returncode == 0


CONTENT_TYPES = """<?xml version="1.0" encoding="UTF-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="json" ContentType="application/json"/>
  <Default Extension="js" ContentType="application/javascript"/>
  <Default Extension="ts" ContentType="text/typescript"/>
  <Default Extension="md" ContentType="text/markdown"/>
  <Default Extension="txt" ContentType="text/plain"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Default Extension="sh" ContentType="application/x-sh"/>
</Types>
"""

VSIXMANIFEST = """<?xml version="1.0" encoding="UTF-8"?>
<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/vsx/manifest/2011">
  <Metadata>
    <Identity Language="en-US" Id="cabol-vscode" Version="{version}" Publisher="zw3rk pte ltd"/>
    <DisplayName>CABOL Language Support</DisplayName>
    <Description xml:space="preserve">Language support for CABOL, PasCard, AdaBasic, CardaLog, Karda, CardaQL, uplC, SPADA, Forthano, LamAda, LinAda, AdaTalk, and Obj-uplC</Description>
  </Metadata>
  <Installation>
    <InstallationTarget Id="Microsoft.VisualStudio.Code"/>
  </Installation>
  <Dependencies/>
  <Assets>
    <Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true"/>
  </Assets>
</PackageManifest>
"""


def build_vsix_python(ext_dir, out_path, version, pkg):
    with zipfile.ZipFile(out_path, "w", zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("[Content_Types].xml", CONTENT_TYPES)
        zf.writestr("extension.vsixmanifest", VSIXMANIFEST.format(version=version))
        for name in ("package.json", "README.md", "CHANGELOG.md"):
            src = os.path.join(ext_dir, name)
            if os.path.isfile(src):
                zf.write(src, f"extension/{name}")
        for name in os.listdir(ext_dir):
            if name.endswith("-language-configuration.json") or name == "language-configuration.json":
                zf.write(os.path.join(ext_dir, name), f"extension/{name}")
        for sub in ("syntaxes", "src", "out"):
            base = os.path.join(ext_dir, sub)
            if not os.path.isdir(base):
                continue
            for root, _dirs, files in os.walk(base):
                if "node_modules" in root:
                    continue
                for f in files:
                    full = os.path.join(root, f)
                    zf.write(full, f"extension/{os.path.relpath(full, ext_dir)}")


def build_vsix(ext_dir, out_dir, version, pkg):
    os.makedirs(out_dir, exist_ok=True)
    vsix_name = f"cabol-vscode-{version}.vsix"
    out_path = os.path.join(out_dir, vsix_name)
    vsce = shutil.which("vsce")
    if vsce:
        proc = subprocess.run(
            [vsce, "package", "--out", out_path], cwd=ext_dir,
            capture_output=True, text=True, timeout=600,
        )
        check(proc.returncode == 0, "vsce package produces .vsix")
        if proc.returncode != 0:
            print(proc.stdout[-4000:] + proc.stderr[-4000:])
            return None
    else:
        print("vsce not installed; building VSIX with the Python standard OpenPackaging zip")
        if not run_tsc(ext_dir, emit=True):
            return None
        build_vsix_python(ext_dir, out_path, version, pkg)
    return out_path


def verify_vsix(out_path):
    check(os.path.isfile(out_path), f"VSIX archive present ({out_path})")
    if not os.path.isfile(out_path):
        return
    with zipfile.ZipFile(out_path) as zf:
        names = set(zf.namelist())
        for required in ("[Content_Types].xml", "extension.vsixmanifest", "extension/package.json", "extension/out/extension.js"):
            check(required in names, f"VSIX contains {required}")
        if "extension/package.json" in names:
            inner = json.loads(zf.read("extension/package.json"))
            check(inner.get("version") == EXPECTED_VERSION, f"VSIX package.json version == {EXPECTED_VERSION}")
        for lang_id, ext in LANGUAGES.items():
            check(any(n.endswith(f"syntaxes/{lang_id}.tmLanguage.json") for n in names), f"VSIX contains {lang_id} grammar")
    print(f"vsix: {out_path} ({os.path.getsize(out_path)} bytes)")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build-vsix", action="store_true", help="package a .vsix into --out-dir and verify its entries")
    parser.add_argument("--out-dir", default="dist", help="directory for the .vsix (default: dist)")
    parser.add_argument("--skip-tsc", action="store_true", help="skip the tsc --noEmit check")
    args = parser.parse_args(argv)

    repo = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ext_dir = os.path.join(repo, "editors", "vscode")
    pkg = validate_manifest(ext_dir)
    if not args.skip_tsc:
        run_tsc(ext_dir, emit=False)
    if args.build_vsix and pkg is not None:
        out_path = build_vsix(ext_dir, os.path.join(repo, args.out_dir), pkg.get("version", EXPECTED_VERSION), pkg)
        if out_path:
            verify_vsix(out_path)
    if FAILURES:
        print(f"\nverify_vscode_ext: {len(FAILURES)} check(s) FAILED")
        return 1
    print("\nverify_vscode_ext: PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
