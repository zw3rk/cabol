/**
 * "Show Generated UPLC" command — opens the LSP-compiled UPLC for
 * the active document in a side-by-side view, decodes the
 * accompanying Source Map V3, and wires selection-sync from the
 * UPLC panel back to the CABOL source.
 *
 * The LSP server exposes the compile via
 *   workspace/executeCommand("cabol.compileToUplc", uri)
 * returning { uplc, sourcemap, errors }. We cache the decoded
 * mappings per source URI, register a TextDocumentContentProvider
 * for a custom "cabol-uplc:" scheme, and listen for selection
 * changes in any cabol-uplc editor to reveal the corresponding
 * range in the CABOL source.
 *
 * Bidirectional sync (source → UPLC) is intentionally NOT wired in
 * this first cut — clicking around in the source while UPLC is
 * open would otherwise re-scroll the UPLC on every keystroke,
 * which feels noisy. A future iteration can opt-in via a setting.
 */
import * as vscode from 'vscode';
import { LanguageClient } from 'vscode-languageclient/node';

/* ── Source-map decoding ──────────────────────────────────────────────────── */

interface SourceMapV3 {
  version: number;
  file: string;
  sourceRoot: string;
  sources: string[];
  names: string[];
  mappings: string;
}

interface DecodedSegment {
  /** 0-indexed line in the generated UPLC text. */
  genLine: number;
  /** 0-indexed column in the generated UPLC text. */
  genCol: number;
  /** 0-indexed line in the CABOL source. */
  srcLine: number;
  /** 0-indexed column in the CABOL source. */
  srcCol: number;
}

const BASE64 =
  'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';

/** Decode a single VLQ string into a list of signed ints. */
function decodeVLQ(s: string): number[] {
  const out: number[] = [];
  let val = 0;
  let shift = 0;
  for (const c of s) {
    const d = BASE64.indexOf(c);
    if (d < 0) continue;
    const cont = d & 0x20;
    const digit = d & 0x1f;
    val |= digit << shift;
    if (cont) {
      shift += 5;
    } else {
      const sign = val & 1;
      const n = val >> 1;
      out.push(sign ? -n : n);
      val = 0;
      shift = 0;
    }
  }
  return out;
}

/** Decode a full Source Map V3 [mappings] string into an array of
 *  (genLine, genCol, srcLine, srcCol) segments. Segments missing
 *  source-position fields are dropped — they can't be navigated to. */
function decodeMappings(mappings: string): DecodedSegment[] {
  const out: DecodedSegment[] = [];
  let genLine = 0;
  let genCol = 0;
  let srcIdx = 0;
  let srcLine = 0;
  let srcCol = 0;
  for (const lineMap of mappings.split(';')) {
    genCol = 0;
    for (const seg of lineMap.split(',')) {
      if (!seg) continue;
      const fields = decodeVLQ(seg);
      if (fields.length < 1) continue;
      genCol += fields[0];
      if (fields.length >= 4) {
        srcIdx += fields[1];
        srcLine += fields[2];
        srcCol += fields[3];
        out.push({ genLine, genCol, srcLine, srcCol });
      }
    }
    genLine++;
  }
  void srcIdx;
  return out;
}

/** Source languages served by the unified cabol-lsp UPLC side-view.
 *  The server dispatches by languageId/extension; bidirectional
 *  .uplc.map sync applies to every entry. */
const SOURCE_LANGUAGE_IDS = new Set([
  'cabol',
  'pascard',
  'adabasic',
  'cardalog',
  'karda',
  'cardaql',
  'uplc-c',
  'spada',
  'forthano',
  'lamada',
  'linada',
  'adatalk',
  'obj-uplc',
]);

/* ── Cached artifacts ─────────────────────────────────────────────────────── */

interface Artifact {
  uplc: string;
  segments: DecodedSegment[];
}

const artifacts = new Map<string /* source URI */, Artifact>();

/** Find the segment in [segments] whose generated position is
 *  closest to (line, col) without going past it — that's the LSP
 *  Source-Map V3 lookup rule (segments are non-overlapping, and
 *  the segment that "owns" a position is the most recent one whose
 *  generated start is ≤ the query position). */
function lookupSegment(
  segs: DecodedSegment[],
  genLine: number,
  genCol: number,
): DecodedSegment | undefined {
  let best: DecodedSegment | undefined;
  for (const s of segs) {
    if (s.genLine > genLine) break;
    if (s.genLine < genLine || (s.genLine === genLine && s.genCol <= genCol))
      best = s;
    else break;
  }
  return best;
}

/** Reverse lookup: given a source position, find the FIRST segment
 *  that maps to it. Several segments may map to the same source
 *  line (one source statement typically produces many UPLC tokens);
 *  we pick the smallest gen position, which usually corresponds to
 *  the start of the statement's UPLC. */
function lookupSegmentBySource(
  segs: DecodedSegment[],
  srcLine: number,
): DecodedSegment | undefined {
  let best: DecodedSegment | undefined;
  for (const s of segs) {
    if (s.srcLine !== srcLine) continue;
    if (
      !best ||
      s.genLine < best.genLine ||
      (s.genLine === best.genLine && s.genCol < best.genCol)
    )
      best = s;
  }
  return best;
}

/* ── Virtual document provider ────────────────────────────────────────────── */

class UplcContentProvider implements vscode.TextDocumentContentProvider {
  private readonly onDidChangeEmitter = new vscode.EventEmitter<vscode.Uri>();
  onDidChange = this.onDidChangeEmitter.event;

  provideTextDocumentContent(uri: vscode.Uri): string {
    const sourceUri = uri.query;
    return (
      artifacts.get(sourceUri)?.uplc ??
      '/* compile in progress or failed — see the CABOL output panel */'
    );
  }

  /** Notify VSCode that the content under [uri] has changed (e.g.
   *  after recompile) so any open editor refreshes. */
  refresh(uri: vscode.Uri) {
    this.onDidChangeEmitter.fire(uri);
  }
}

/* ── Public registration ──────────────────────────────────────────────────── */

/** Build the cabol-uplc:* URI that backs the UPLC view for a given
 *  CABOL source file. The fragment carries the source URI so the
 *  content provider knows which artifact to serve. */
function makeUplcUri(sourceUri: vscode.Uri): vscode.Uri {
  return vscode.Uri.parse(
    `cabol-uplc:${sourceUri.path}.uplc?${encodeURIComponent(
      sourceUri.toString(),
    )}`,
  );
}

interface CompileResponse {
  uplc: string;
  sourcemap: string;
  errors: Array<{ stage: string; message: string }>;
}

export function registerUplcView(
  context: vscode.ExtensionContext,
  client: LanguageClient,
  outputChannel: vscode.OutputChannel,
): void {
  const provider = new UplcContentProvider();
  context.subscriptions.push(
    vscode.workspace.registerTextDocumentContentProvider(
      'cabol-uplc',
      provider,
    ),
  );

  /* Free cached artifacts when the underlying CABOL source closes.
     Without this the Map grows for every opened-then-closed file
     across the lifetime of the extension host. We also close any
     cabol-uplc editor backed by the artifact so the side view
     doesn't linger as a "stale" buffer. */
  context.subscriptions.push(
    vscode.workspace.onDidCloseTextDocument((doc) => {
      if (!SOURCE_LANGUAGE_IDS.has(doc.languageId)) return;
      const sourceKey = doc.uri.toString();
      if (!artifacts.has(sourceKey)) return;
      artifacts.delete(sourceKey);
      const uplcUri = makeUplcUri(doc.uri).toString();
      vscode.window.visibleTextEditors
        .filter((ed) => ed.document.uri.toString() === uplcUri)
        .forEach((ed) => {
          // Best-effort close: VSCode doesn't expose an editor-level
          // close API, but hiding the editor frees the doc when no
          // other view holds it.
          vscode.window
            .showTextDocument(ed.document, { preview: false })
            .then(() =>
              vscode.commands.executeCommand(
                'workbench.action.closeActiveEditor',
              ),
            );
        });
    }),
  );

  /* Same when a CABOL file is renamed / moved — the URI key
     becomes stale. Drop the entry; the next showGeneratedUplc
     will rebuild it under the new URI. */
  context.subscriptions.push(
    vscode.workspace.onDidRenameFiles((e) => {
      for (const file of e.files) {
        const oldKey = file.oldUri.toString();
        if (artifacts.has(oldKey)) artifacts.delete(oldKey);
      }
    }),
  );

  /* Compile + open in side panel. */
  context.subscriptions.push(
    vscode.commands.registerCommand('cabol.showGeneratedUplc', async () => {
      const editor = vscode.window.activeTextEditor;
      if (!editor || !SOURCE_LANGUAGE_IDS.has(editor.document.languageId)) {
        vscode.window.showInformationMessage(
          'cabol.showGeneratedUplc: active editor must be one of the thirteen CABOL-family source files',
        );
        return;
      }
      const sourceUri = editor.document.uri;
      const sourceKey = sourceUri.toString();
      outputChannel.appendLine(`Compiling ${sourceUri.path} to UPLC...`);

      let result: CompileResponse;
      try {
        result = (await client.sendRequest('workspace/executeCommand', {
          command: 'cabol.compileToUplc',
          arguments: [sourceKey],
        })) as CompileResponse;
      } catch (err) {
        vscode.window.showErrorMessage(`cabol.compileToUplc failed: ${err}`);
        return;
      }
      if (result.errors && result.errors.length > 0) {
        for (const e of result.errors) {
          outputChannel.appendLine(`[${e.stage}] ${e.message}`);
        }
        outputChannel.show(true);
        vscode.window.showErrorMessage(
          `CABOL compile failed (${result.errors.length} error[s]). See the CABOL output panel.`,
        );
        return;
      }
      let segments: DecodedSegment[] = [];
      try {
        const parsed = JSON.parse(result.sourcemap) as SourceMapV3;
        segments = decodeMappings(parsed.mappings);
      } catch (err) {
        outputChannel.appendLine(`Source-map decode failed: ${err}`);
      }
      artifacts.set(sourceKey, { uplc: result.uplc, segments });

      const uplcUri = makeUplcUri(sourceUri);
      provider.refresh(uplcUri);
      const doc = await vscode.workspace.openTextDocument(uplcUri);
      await vscode.languages.setTextDocumentLanguage(doc, 'plaintext');
      await vscode.window.showTextDocument(doc, {
        viewColumn: vscode.ViewColumn.Beside,
        preview: false,
        preserveFocus: false,
      });
    }),
  );

  /* Re-compile silently when the underlying CABOL source changes
     AND a UPLC view is open for it. */
  context.subscriptions.push(
    vscode.workspace.onDidSaveTextDocument(async (doc) => {
      if (!SOURCE_LANGUAGE_IDS.has(doc.languageId)) return;
      const sourceKey = doc.uri.toString();
      if (!artifacts.has(sourceKey)) return;
      try {
        const result = (await client.sendRequest('workspace/executeCommand', {
          command: 'cabol.compileToUplc',
          arguments: [sourceKey],
        })) as CompileResponse;
        if (result.errors && result.errors.length > 0) return;
        let segments: DecodedSegment[] = [];
        try {
          const parsed = JSON.parse(result.sourcemap) as SourceMapV3;
          segments = decodeMappings(parsed.mappings);
        } catch {
          /* swallow — keep stale segments */
        }
        artifacts.set(sourceKey, { uplc: result.uplc, segments });
        provider.refresh(makeUplcUri(doc.uri));
      } catch (err) {
        outputChannel.appendLine(`Recompile on save failed: ${err}`);
      }
    }),
  );

  /* Reverse hover: in the UPLC view, hovering a token shows the
     source location and the line of CABOL that produced it. The
     forward direction (click → reveal source) is the selection-sync
     handler below; this gives ambient context without requiring
     navigation. Reads from the same cached artifact so it's cheap. */
  context.subscriptions.push(
    vscode.languages.registerHoverProvider(
      { scheme: 'cabol-uplc' },
      {
        async provideHover(doc, pos) {
          const sourceKey = decodeURIComponent(doc.uri.query);
          const art = artifacts.get(sourceKey);
          if (!art) return;
          const seg = lookupSegment(art.segments, pos.line, pos.character);
          if (!seg) return;
          const sourceUri = vscode.Uri.parse(sourceKey);
          let sourceLine = '';
          let sourceLanguage = 'cabol';
          try {
            const sourceDoc = await vscode.workspace.openTextDocument(sourceUri);
            sourceLanguage = sourceDoc.languageId;
            if (seg.srcLine < sourceDoc.lineCount) {
              sourceLine = sourceDoc.lineAt(seg.srcLine).text;
            }
          } catch {
            /* document unreadable — fall through with empty preview */
          }
          const md = new vscode.MarkdownString();
          md.isTrusted = true;
          md.appendMarkdown(
            `**Source:** \`${sourceUri.path.split('/').pop()}:${seg.srcLine + 1}:${seg.srcCol + 1}\`\n\n`,
          );
          if (sourceLine !== '') {
            md.appendCodeblock(sourceLine, sourceLanguage);
          }
          return new vscode.Hover(md);
        },
      },
    ),
  );

  /* Selection sync. UPLC → source is always on (it's the primary
     mode of the UPLC view). Source → UPLC is opt-in via
     [cabol.uplcView.sourceToUplcSync] because moving the cursor in
     a source file would otherwise re-scroll the UPLC on every
     keystroke. */
  context.subscriptions.push(
    vscode.window.onDidChangeTextEditorSelection(async (e) => {
      const doc = e.textEditor.document;

      // ── UPLC → source ───────────────────────────────────────────
      if (doc.uri.scheme === 'cabol-uplc') {
        const sourceKey = decodeURIComponent(doc.uri.query);
        const art = artifacts.get(sourceKey);
        if (!art) return;
        const pos = e.textEditor.selection.active;
        const seg = lookupSegment(art.segments, pos.line, pos.character);
        if (!seg) return;
        const sourceUri = vscode.Uri.parse(sourceKey);
        const sourceDoc = await vscode.workspace.openTextDocument(sourceUri);
        const sourceEditor = vscode.window.visibleTextEditors.find(
          (ed) => ed.document.uri.toString() === sourceKey,
        );
        const range = new vscode.Range(
          seg.srcLine,
          seg.srcCol,
          seg.srcLine,
          seg.srcCol + 1,
        );
        if (sourceEditor) {
          sourceEditor.revealRange(
            range,
            vscode.TextEditorRevealType.InCenterIfOutsideViewport,
          );
          sourceEditor.selection = new vscode.Selection(range.start, range.end);
        } else {
          await vscode.window.showTextDocument(sourceDoc, {
            viewColumn: vscode.ViewColumn.One,
            selection: range,
            preserveFocus: true,
          });
        }
        return;
      }

      // ── source → UPLC (opt-in) ──────────────────────────────────
      if (doc.uri.scheme !== 'file' || !SOURCE_LANGUAGE_IDS.has(doc.languageId)) return;
      const enabled = vscode.workspace
        .getConfiguration('cabol')
        .get<boolean>('uplcView.sourceToUplcSync', false);
      if (!enabled) return;
      const sourceKey = doc.uri.toString();
      const art = artifacts.get(sourceKey);
      if (!art) return;
      const uplcUri = makeUplcUri(doc.uri);
      const uplcEditor = vscode.window.visibleTextEditors.find(
        (ed) => ed.document.uri.toString() === uplcUri.toString(),
      );
      if (!uplcEditor) return;
      const pos = e.textEditor.selection.active;
      const seg = lookupSegmentBySource(art.segments, pos.line);
      if (!seg) return;
      const uplcRange = new vscode.Range(
        seg.genLine,
        seg.genCol,
        seg.genLine,
        seg.genCol + 1,
      );
      uplcEditor.revealRange(
        uplcRange,
        vscode.TextEditorRevealType.InCenterIfOutsideViewport,
      );
      uplcEditor.selection = new vscode.Selection(uplcRange.start, uplcRange.end);
    }),
  );
}
