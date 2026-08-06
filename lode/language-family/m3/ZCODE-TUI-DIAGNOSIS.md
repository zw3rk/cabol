# ZCode CLI TUI diagnosis (macOS)

**Date:** 2026-08-06  
**Host:** macOS arm64  
**Desktop app:** `/Applications/ZCode.app` — CFBundleShortVersionString **3.6.5** (build 3.6.5.4145), bundle id `dev.zcode.app`  
**CLI bundle:** `zcode` **0.16.1** at `Contents/Resources/glm/zcode.cjs`  
**Branch note:** diagnosis only; no app binary changes.

## Symptom

```text
node /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs tui
# or
ELECTRON_RUN_AS_NODE=1 /Applications/ZCode.app/Contents/MacOS/ZCode \
  /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs tui
```

```text
Error: Cannot find package '@zcode/tui' imported from
  .../Contents/Resources/glm/zcode.cjs
```

Headless works:

```text
ELECTRON_RUN_AS_NODE=1 /Applications/ZCode.app/Contents/MacOS/ZCode \
  /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs \
  --prompt "reply with only: ok"
# → ok
```

`zcode doctor` (same Electron-as-node entry):

```text
version: 0.16.1
process: zcode-cli
node: v24.14.0
platform: darwin/arm64
sea: no (optional)
default artifact: node-bundle
```

## Root cause

**Packaging bug / incomplete node-bundle ship:** the CLI loads TUI via a bare dynamic import of `@zcode/tui` when not running as a Node SEA binary. This install is a **node-bundle** (not SEA), and **`@zcode/tui` is not present anywhere in the app** and is **not published on the public npm registry**.

### Loader logic (from `zcode.cjs`)

De-minified shape of `loadTuiRuntime`:

```js
// constants
const RUNTIME_PREFIX = "zcode-tui-runtime/";
const MANIFEST_ASSET = "zcode-tui-runtime/manifest.json";
const ENTRY = "node_modules/@zcode/tui/dist/index.js";
const VERSION = "0.16.1"; // hard-coded next to cache path

async function loadTuiRuntime() {
  const sea = await import("node:sea");
  if (!sea.isSea()) {
    // ← THIS PATH on Electron-as-node / plain node
    return await import("@zcode/tui");
  }
  // SEA-only: extract embedded assets to
  //   ~/Library/Caches/zcode/sea-assets/0.16.1/<target>/<hash>/
  // then import file URL of .../node_modules/@zcode/tui/dist/index.js
  const dir = await ensureSeaTuiRuntime(sea);
  return await import(pathToFileURL(join(dir, ENTRY)).href);
}
```

TUI command path:

```js
const runTui = deps.runTui ?? (await loadTuiRuntime()).runTui;
```

So:

| Runtime shape | Expected TUI source | This Mac install |
|---|---|---|
| Node SEA binary | Embedded SEA assets `zcode-tui-runtime/*` → cache → `node_modules/@zcode/tui/dist/index.js` | **Not SEA** (`doctor: sea: no`) |
| node-bundle (`zcode.cjs`) | Package resolution of `@zcode/tui` next to / on `NODE_PATH` | **Package missing** |

Bundle meta confirms node-bundle packaging:

```json
// Contents/Resources/glm/.node-bundle-meta.json
{
  "runtime": "electron-node",
  "entry": "zcode.cjs",
  "platform": "darwin-arm64",
  "source": "apps/zcode-cli/packages/cli/dist/zcode.cjs"
}
```

MacOS binary is a thin Electron launcher (~53 KiB), not a SEA host with embedded TUI assets.

## Evidence paths

| Check | Result |
|---|---|
| Import style | **Dynamic** `import("@zcode/tui")` only (one mention of the package name in the whole `zcode.cjs`) |
| `glm/packages/` | Plugins only (android-emulator, browser-use, document-skills, ios-simulator, restore-legacy-sessions, skill-creator, zcode-guide) — **no `@zcode/tui`** |
| `glm/node_modules/` | **Absent** |
| `app.asar` | ~24k files; **zero** paths containing `tui` or `@zcode` (header fully walked) |
| `app.asar.unpacked/` | Only native `node-pty` + `ssh2` fragments |
| `~/Library/Caches/zcode/sea-assets` | **Does not exist** (SEA extract never ran / no assets) |
| Public npm `@zcode/tui` | **HTTP 404** (`npm view @zcode/tui`) |
| External dynamic imports in `zcode.cjs` | `@zcode/tui`, `playwright-core`, `ripgrep`, `http`/`https` — only `@zcode/tui` is required for `tui` and is missing |
| Upstream bug report | [zai-org/feedback#51](https://github.com/zai-org/feedback/issues/51) — same error; `@zcode/tui` verified absent from install (reported on older 3.1.6 / CLI 0.14.9; **still true on 3.6.5 / CLI 0.16.1**) |

## Attempted / ruled-out fixes

| Strategy | Result |
|---|---|
| `NODE_PATH` to an in-app module dir | **No target.** Package not inside the app. |
| Extract from `app.asar` | **Nothing to extract.** No `@zcode/tui` in asar index. |
| SEA cache reuse | **Empty.** Not SEA; no `getRawAsset("zcode-tui-runtime/...")`. |
| `npm install @zcode/tui` | **404** on registry.npmjs.org. |
| Symlink public package | **Impossible** (not public). |
| Alternate official entry (`app-server`) | Starts without TUI (stdio protocol); **not a TUI substitute**. |
| Reinstall same app packaging | **Will not fix** if build still ships node-bundle without the package (current 3.6.5 still broken). |
| Patch `zcode.cjs` to skip import | Would need a full `runTui` implementation; not recoverable from this bundle alone. |

### What still works (no TUI)

```bash
ELECTRON_RUN_AS_NODE=1 \
  /Applications/ZCode.app/Contents/MacOS/ZCode \
  /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs \
  --prompt '...'
```

Coding Plan API key config is sufficient for headless; TUI is the broken path.

## Is it fixable without an upstream app rebuild?

| Path | Fixable locally? | Notes |
|---|---|---|
| **Official TUI from this app tree** | **No** | Missing proprietary package + non-SEA packaging. No NODE_PATH / asar / reinstall-of-same-bits fix. |
| **Upstream ship** | **Yes (required for official TUI)** | Bundle `@zcode/tui` next to `zcode.cjs`, or ship SEA with embedded `zcode-tui-runtime`, or inline TUI into the cjs bundle. |
| **Third-party TUI shim** | **Maybe (community)** | Unofficial [kingsword09/zcode-cli](https://github.com/kingsword09/zcode-cli) / npm `zcode-app-cli` extracts upstream `glm` runtime and **injects a local `@zcode/tui`** built on `@earendil-works/pi-tui`. Not affiliated with Z.ai; license/redistribution of extracted runtime is on the user. Not tested in this diagnosis. |
| **Desktop GUI** | Separate | Out of scope; feedback#51 also reported desktop issues. |

**Verdict:** for the **official** CLI TUI shipped inside ZCode.app, this is **not fixable by a safe local packaging workaround**. It needs an **upstream rebuild/ship** that includes `@zcode/tui` (or a SEA artifact with embedded TUI assets). Headless remains usable; optional community shim if interactive TUI is mandatory before upstream.

## Recommended next step

1. **Primary:** track / ping upstream packaging fix ([zai-org/feedback#51](https://github.com/zai-org/feedback/issues/51) or newer equivalent). Desired ship criteria:
   - `zcode doctor` still node-bundle **or** SEA, **and**
   - `tui` starts without `Cannot find package '@zcode/tui'`, **and**
   - either `glm/node_modules/@zcode/tui` (or equivalent) exists, or SEA assets extract cleanly.
2. **Until then:** use headless:

   ```bash
   alias zcode-headless='ELECTRON_RUN_AS_NODE=1 /Applications/ZCode.app/Contents/MacOS/ZCode /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs'
   zcode-headless --prompt '...'
   ```

3. **Only if interactive TUI is blocking and third-party is acceptable:** evaluate `zcode-app-cli` separately (not endorsed here; verify credentials/config isolation).

## Verification commands

```bash
# Doctor / packaging shape
ELECTRON_RUN_AS_NODE=1 \
  /Applications/ZCode.app/Contents/MacOS/ZCode \
  /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs doctor --verbose

# TUI (expected fail until upstream)
timeout 5 ELECTRON_RUN_AS_NODE=1 \
  /Applications/ZCode.app/Contents/MacOS/ZCode \
  /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs tui
# → Error: Cannot find package '@zcode/tui' ...

# Headless (expected success with Coding Plan config)
timeout 30 ELECTRON_RUN_AS_NODE=1 \
  /Applications/ZCode.app/Contents/MacOS/ZCode \
  /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs \
  --prompt 'reply with only: ok'

# Prove package is not on disk / npm
test ! -e /Applications/ZCode.app/Contents/Resources/glm/node_modules/@zcode/tui && echo 'no local @zcode/tui'
npm view @zcode/tui 2>&1 | head -5   # 404

# Prove asar has no tui (optional; needs python parse of asar header)
# (see investigation notes: 0 paths matching tui / @zcode)
```

### One-liner status (2026-08-06)

There is **no working official one-liner** that launches TUI from this install. Import fails in &lt;1s with the missing-package error (verified with `timeout 5` on both `node …/zcode.cjs tui` and Electron-as-node).

Working headless one-liner:

```bash
ELECTRON_RUN_AS_NODE=1 /Applications/ZCode.app/Contents/MacOS/ZCode /Applications/ZCode.app/Contents/Resources/glm/zcode.cjs --prompt '…'
```

## Classification

**Needs upstream ship** (missing distributed dependency for the default `node-bundle` artifact).  
Not a local config error. Not fixed by reinstall of the same packaging. Not recoverable from asar/SEA assets already on disk.
