/**
 * "Show Generated Midnight" command — opens the LSP-compiled Midnight
 * artifacts for the active document in a side-by-side view, and wires
 * selection-sync from the Midnight IR panel back to the source
 * (CABOL, PasCard, AdaBasic, CardaLog, or Karda).
 *
 * The LSP server exposes the compile via
 *   workspace/executeCommand("cabol.compileToMidnight", uri)
 * returning { backendMode, compact, midnightIr, midnightAbi,
 * midnightPreviewSummary, proofPlan, directZkir*, diagnostics,
 * diagnosticsJson, errors }. There is no VLQ source map on this
 * target: the midnight-ir JSON carries a "location" object
 * ({filename, line_start, line_end, col_start, col_end} — lines
 * 1-based, columns 0-based) on every declaration, statement,
 * circuit and diagnostic. We scan the served JSON text for those
 * objects and treat each as a navigation segment keyed by its
 * offset in the generated text, using the same
 * closest-preceding-segment lookup rule as the UPLC view.
 *
 * A second command, "Show Generated Midnight Artifact…", opens any of
 * the other returned artifacts (ABI, preview summary, proof plan,
 * direct-ZKIR stages, machine diagnostics) via a quick-pick — the
 * client-side counterpart of the artifactNavigation block in
 * contract.midnight-preview-summary.json.
 *
 * Bidirectional sync (source → Midnight IR) is opt-in via
 * [cabol.midnightView.sourceToMidnightSync], mirroring the UPLC view.
 */
import * as vscode from 'vscode';
import { LanguageClient } from 'vscode-languageclient/node';

/* ── Midnight IR span extraction ──────────────────────────────────────────── */

/** A source span as emitted by the midnight backend. Lines are
 *  1-based, columns 0-based (verified against golden artifacts:
 *  col_start 4 lands on the 'D' of DOMAIN-SEPARATOR at index 4). */
interface IrSpan {
  filename: string;
  lineStart: number;
  lineEnd: number;
  colStart: number;
  colEnd: number;
}

interface LocatedSpan {
  /** 0-indexed line of the "location" key in the generated JSON text. */
  genLine: number;
  /** 0-indexed column of the "location" key in the generated JSON text. */
  genCol: number;
  span: IrSpan;
}

/** Return the text offset just past the '{' that closes the object
 *  opened at [open] (which must be the index of '{'), honouring
 *  string literals and escapes, or -1 if the braces never balance. */
function matchingBrace(text: string, open: number): number {
  let depth = 0;
  let inString = false;
  let escaped = false;
  for (let i = open; i < text.length; i++) {
    const c = text[i];
    if (inString) {
      if (escaped) escaped = false;
      else if (c === '\\') escaped = true;
      else if (c === '"') inString = false;
      continue;
    }
    if (c === '"') inString = true;
    else if (c === '{') depth++;
    else if (c === '}') {
      depth--;
      if (depth === 0) return i + 1;
    }
  }
  return -1;
}

/** Scan midnight-ir JSON text for "location" objects and return them
 *  as navigation segments in document order. Locations with a
 *  non-positive line_start are synthetic (no source) and dropped. */
function extractSpans(irText: string): LocatedSpan[] {
  // Line-start offset table for offset → (line, col) conversion.
  const lineStarts: number[] = [0];
  for (let i = 0; i < irText.length; i++) {
    if (irText[i] === '\n') lineStarts.push(i + 1);
  }
  const toLineCol = (offset: number): [number, number] => {
    let lo = 0;
    let hi = lineStarts.length - 1;
    while (lo < hi) {
      const mid = (lo + hi + 1) >> 1;
      if (lineStarts[mid] <= offset) lo = mid;
      else hi = mid - 1;
    }
    return [lo, offset - lineStarts[lo]];
  };

  const out: LocatedSpan[] = [];
  const keyRe = /"location"\s*:\s*\{/g;
  let m: RegExpExecArray | null;
  while ((m = keyRe.exec(irText)) !== null) {
    const open = irText.indexOf('{', m.index);
    const close = matchingBrace(irText, open);
    if (close < 0) break;
    let parsed: unknown;
    try {
      parsed = JSON.parse(irText.slice(open, close));
    } catch {
      continue;
    }
    const o = parsed as Record<string, unknown>;
    const lineStart = Number(o['line_start'] ?? 0);
    if (!Number.isFinite(lineStart) || lineStart <= 0) continue;
    const [genLine, genCol] = toLineCol(m.index);
    out.push({
      genLine,
      genCol,
      span: {
        filename: String(o['filename'] ?? ''),
        lineStart,
        lineEnd: Number(o['line_end'] ?? lineStart),
        colStart: Number(o['col_start'] ?? 1),
        colEnd: Number(o['col_end'] ?? 1),
      },
    });
  }
  return out;
}

/** Find the segment whose generated position is closest to
 *  (line, col) without going past it — mirrors the Source-Map V3
 *  lookup rule used by the UPLC view: the statement that "owns" a
 *  position is the most recent one whose location key starts at or
 *  before the query position. */
function lookupSpan(
  spans: LocatedSpan[],
  genLine: number,
  genCol: number,
): LocatedSpan | undefined {
  let best: LocatedSpan | undefined;
  for (const s of spans) {
    if (s.genLine > genLine) break;
    if (s.genLine < genLine || (s.genLine === genLine && s.genCol <= genCol))
      best = s;
    else break;
  }
  return best;
}

/** Reverse lookup: given a 1-based source line, find the FIRST
 *  segment whose span contains it (smallest generated position). */
/** Source languages served by the unified cabol-lsp Midnight
 *  side-view. The server dispatches by languageId/extension;
 *  bidirectional midnight-ir sync applies to every entry. */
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
]);

function lookupSpanBySource(
  spans: LocatedSpan[],
  srcLine: number,
): LocatedSpan | undefined {
  let best: LocatedSpan | undefined;
  for (const s of spans) {
    if (s.span.lineStart > srcLine || s.span.lineEnd < srcLine) continue;
    if (
      !best ||
      s.genLine < best.genLine ||
      (s.genLine === best.genLine && s.genCol < best.genCol)
    )
      best = s;
  }
  return best;
}

/* ── Cached artifacts ─────────────────────────────────────────────────────── */

/** Descriptor for one viewable artifact in the compile response. */
interface ArtifactEntry {
  /** Response field name, also used as the virtual-document key. */
  key: string;
  /** Quick-pick label. */
  label: string;
  /** VSCode language id for the opened document. */
  language: string;
  /** Pre-rendered text content. */
  content: string;
}

interface MidnightArtifact {
  /** Raw midnightIr JSON text (primary navigation document). */
  ir: string;
  spans: LocatedSpan[];
  entries: ArtifactEntry[];
}

const artifacts = new Map<string /* source URI */, MidnightArtifact>();

interface NamedFile {
  path: string;
  content: string;
}

interface CompileDiagnostic {
  severity: string;
  code: string;
  message: string;
}

interface CompileResponse {
  backendMode?: string;
  backendModePolicy?: string;
  compact?: string;
  midnightIr?: string;
  midnightAbi?: string;
  midnightPreviewSummary?: string;
  proofPlan?: string;
  directZkirPlan?: string;
  directZkirBoundary?: string;
  directZkirDraft?: string;
  directZkirWireProgram?: string;
  directZkirEncoderInput?: string;
  directZkirOfficialEmitter?: string;
  directZkirOfficialEmitterMap?: string;
  directZkirOfficialText?: string;
  directZkirRawPreview?: string;
  directZkirRawPreviewMaps?: NamedFile[];
  directZkirRawPreviewPrograms?: NamedFile[];
  directZkirRawEncoder?: string;
  directZkirRawEncoderPrograms?: NamedFile[];
  directZkirRawTextCandidate?: string;
  directZkirRawTextCandidateFiles?: NamedFile[];
  directZkirRawTextCandidateMaps?: NamedFile[];
  directZkirRawArtifact?: string;
  directZkirRawArtifactFiles?: NamedFile[];
  directZkirRawArtifactMaps?: NamedFile[];
  directZkirComparison?: string;
  diagnostics?: CompileDiagnostic[];
  diagnosticsJson?: string;
  errors?: Array<{ stage: string; message: string }>;
}

/** Render a list of {path, content} files as one virtual document
 *  with separator banners, so multi-file artifact sets stay
 *  navigable in a single editor. */
function renderFileSet(files: NamedFile[] | undefined): string {
  if (!files || files.length === 0) return '';
  return files
    .map((f) => `// ──── ${f.path} ${'─'.repeat(Math.max(4, 60 - f.path.length))}\n\n${f.content}`)
    .join('\n\n');
}

/** Build the viewable artifact set from a compile response. The
 *  first entry is always the midnight IR — it is the navigation
 *  document the selection-sync handlers read. Order mirrors the
 *  artifactNavigation block in the preview summary. */
function buildEntries(result: CompileResponse): ArtifactEntry[] {
  const json = (key: string, label: string, content: string | undefined) => ({
    key,
    label,
    language: 'json',
    content: content ?? '',
  });
  const entries: ArtifactEntry[] = [
    json('midnightIr', 'Midnight IR', result.midnightIr),
    {
      key: 'compact',
      label: 'Compact source',
      language: 'plaintext',
      content: result.compact ?? '',
    },
    json('midnightAbi', 'Midnight ABI', result.midnightAbi),
    json(
      'midnightPreviewSummary',
      'Preview summary',
      result.midnightPreviewSummary,
    ),
    json('proofPlan', 'Proof plan', result.proofPlan),
    json('directZkirPlan', 'Direct ZKIR plan', result.directZkirPlan),
    json('directZkirBoundary', 'Direct ZKIR boundary', result.directZkirBoundary),
    json('directZkirDraft', 'Direct ZKIR draft', result.directZkirDraft),
    json(
      'directZkirWireProgram',
      'Direct ZKIR wire program',
      result.directZkirWireProgram,
    ),
    json(
      'directZkirEncoderInput',
      'Direct ZKIR encoder input',
      result.directZkirEncoderInput,
    ),
    json(
      'directZkirOfficialEmitter',
      'Direct ZKIR official emitter',
      result.directZkirOfficialEmitter,
    ),
    json(
      'directZkirOfficialEmitterMap',
      'Direct ZKIR official emitter map',
      result.directZkirOfficialEmitterMap,
    ),
    json(
      'directZkirOfficialText',
      'Direct ZKIR official text',
      result.directZkirOfficialText,
    ),
    json('directZkirRawPreview', 'Direct ZKIR raw preview', result.directZkirRawPreview),
    json(
      'directZkirRawPreviewMaps',
      'Direct ZKIR raw preview maps',
      renderFileSet(result.directZkirRawPreviewMaps),
    ),
    json(
      'directZkirRawPreviewPrograms',
      'Direct ZKIR raw preview programs',
      renderFileSet(result.directZkirRawPreviewPrograms),
    ),
    json('directZkirRawEncoder', 'Direct ZKIR raw encoder', result.directZkirRawEncoder),
    json(
      'directZkirRawEncoderPrograms',
      'Direct ZKIR raw encoder programs',
      renderFileSet(result.directZkirRawEncoderPrograms),
    ),
    json(
      'directZkirRawTextCandidate',
      'Direct ZKIR raw text candidate',
      result.directZkirRawTextCandidate,
    ),
    json(
      'directZkirRawTextCandidateFiles',
      'Direct ZKIR raw text candidate files',
      renderFileSet(result.directZkirRawTextCandidateFiles),
    ),
    json(
      'directZkirRawTextCandidateMaps',
      'Direct ZKIR raw text candidate maps',
      renderFileSet(result.directZkirRawTextCandidateMaps),
    ),
    json(
      'directZkirRawArtifact',
      'Direct ZKIR raw artifact',
      result.directZkirRawArtifact,
    ),
    json(
      'directZkirRawArtifactFiles',
      'Direct ZKIR raw artifact files',
      renderFileSet(result.directZkirRawArtifactFiles),
    ),
    json(
      'directZkirRawArtifactMaps',
      'Direct ZKIR raw artifact maps',
      renderFileSet(result.directZkirRawArtifactMaps),
    ),
    json('directZkirComparison', 'Direct ZKIR comparison', result.directZkirComparison),
    json('diagnosticsJson', 'Machine diagnostics', result.diagnosticsJson),
  ];
  // Drop artifacts the backend did not produce for this contract —
  // showing an empty buffer for a stage that never ran reads as a
  // bug, not as absence. midnightIr stays even when empty so the
  // primary command always opens something.
  return entries.filter((e, i) => i === 0 || e.content !== '');
}

/* ── Virtual document provider ────────────────────────────────────────────── */

class MidnightContentProvider implements vscode.TextDocumentContentProvider {
  private readonly onDidChangeEmitter = new vscode.EventEmitter<vscode.Uri>();
  onDidChange = this.onDidChangeEmitter.event;

  provideTextDocumentContent(uri: vscode.Uri): string {
    const sourceKey = decodeURIComponent(uri.query);
    const key = artifactKeyOf(uri);
    const art = artifacts.get(sourceKey);
    const entry = art?.entries.find((e) => e.key === key);
    return (
      entry?.content ??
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

/** The artifact key is the last path segment of the virtual URI. */
function artifactKeyOf(uri: vscode.Uri): string {
  const slash = uri.path.lastIndexOf('/');
  return slash < 0 ? uri.path : uri.path.slice(slash + 1);
}

/** Build the cabol-midnight:* URI that serves [artifactKey] for a
 *  given CABOL source file. The query carries the source URI so the
 *  content provider knows which artifact cache to read. */
function makeMidnightUri(
  sourceUri: vscode.Uri,
  artifactKey: string,
): vscode.Uri {
  return vscode.Uri.parse(
    `cabol-midnight:${sourceUri.path}.midnight/${artifactKey}?${encodeURIComponent(
      sourceUri.toString(),
    )}`,
  );
}

/** True when [doc] is the midnight-ir navigation document (the only
 *  artifact with source spans). */
function isIrDocument(doc: vscode.TextDocument): boolean {
  return doc.uri.scheme === 'cabol-midnight' && artifactKeyOf(doc.uri) === 'midnightIr';
}

export function registerMidnightView(
  context: vscode.ExtensionContext,
  client: LanguageClient,
  outputChannel: vscode.OutputChannel,
): void {
  const provider = new MidnightContentProvider();
  context.subscriptions.push(
    vscode.workspace.registerTextDocumentContentProvider(
      'cabol-midnight',
      provider,
    ),
  );

  /** Compile [sourceUri] via the LSP and refresh the artifact cache.
   *  Returns the cached artifact, or undefined when the compile
   *  failed (errors are surfaced to the output panel + a message). */
  async function compileAndCache(
    sourceUri: vscode.Uri,
    opts: { silent: boolean },
  ): Promise<MidnightArtifact | undefined> {
    const sourceKey = sourceUri.toString();
    let result: CompileResponse;
    try {
      result = (await client.sendRequest('workspace/executeCommand', {
        command: 'cabol.compileToMidnight',
        arguments: [sourceKey],
      })) as CompileResponse;
    } catch (err) {
      if (!opts.silent)
        vscode.window.showErrorMessage(`cabol.compileToMidnight failed: ${err}`);
      return undefined;
    }
    if (result.errors && result.errors.length > 0) {
      for (const e of result.errors) {
        outputChannel.appendLine(`[${e.stage}] ${e.message}`);
      }
      if (!opts.silent) {
        outputChannel.show(true);
        vscode.window.showErrorMessage(
          `CABOL Midnight compile failed (${result.errors.length} error[s]). See the CABOL output panel.`,
        );
      }
      return undefined;
    }
    if (result.diagnostics) {
      for (const d of result.diagnostics) {
        outputChannel.appendLine(`[midnight:${d.severity}] ${d.code}: ${d.message}`);
      }
    }
    const ir = result.midnightIr ?? '';
    let spans: LocatedSpan[] = [];
    try {
      spans = extractSpans(ir);
    } catch (err) {
      outputChannel.appendLine(`Midnight IR span extraction failed: ${err}`);
    }
    const art: MidnightArtifact = { ir, spans, entries: buildEntries(result) };
    artifacts.set(sourceKey, art);
    return art;
  }

  /** Compile (or reuse the cache) and open one artifact beside the
   *  source. */
  async function compileAndShow(
    sourceUri: vscode.Uri,
    artifactKey: string,
  ): Promise<void> {
    const sourceKey = sourceUri.toString();
    outputChannel.appendLine(
      `Compiling ${sourceUri.path} to Midnight (${artifactKey})...`,
    );
    const art = await compileAndCache(sourceUri, { silent: false });
    if (!art) return;
    const entry = art.entries.find((e) => e.key === artifactKey);
    if (!entry) {
      vscode.window.showInformationMessage(
        `cabol: artifact '${artifactKey}' was not produced for this contract.`,
      );
      return;
    }
    const uri = makeMidnightUri(sourceUri, artifactKey);
    provider.refresh(uri);
    const doc = await vscode.workspace.openTextDocument(uri);
    await vscode.languages.setTextDocumentLanguage(doc, entry.language);
    await vscode.window.showTextDocument(doc, {
      viewColumn: vscode.ViewColumn.Beside,
      preview: false,
      preserveFocus: false,
    });
  }

  /** Resolve the CABOL source URI for a command invocation: an
   *  explicit URI argument (code lens) wins, then the active editor. */
  function resolveSourceUri(arg: unknown): vscode.Uri | undefined {
    if (typeof arg === 'string') return vscode.Uri.parse(arg);
    if (arg instanceof vscode.Uri) return arg;
    const editor = vscode.window.activeTextEditor;
    if (editor && SOURCE_LANGUAGE_IDS.has(editor.document.languageId))
      return editor.document.uri;
    return undefined;
  }

  /* Free cached artifacts when the underlying CABOL source closes,
     and close any cabol-midnight editors backed by it. Mirrors the
     UPLC view's lifecycle handling. */
  context.subscriptions.push(
    vscode.workspace.onDidCloseTextDocument((doc) => {
      if (!SOURCE_LANGUAGE_IDS.has(doc.languageId)) return;
      const sourceKey = doc.uri.toString();
      if (!artifacts.has(sourceKey)) return;
      artifacts.delete(sourceKey);
      const prefix = `cabol-midnight:${doc.uri.path}.midnight/`;
      vscode.window.visibleTextEditors
        .filter((ed) => ed.document.uri.toString().startsWith(prefix))
        .forEach((ed) => {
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

  /* Same when a CABOL file is renamed / moved — the URI key becomes
     stale. Drop the entry; the next showGeneratedMidnight rebuilds
     it under the new URI. */
  context.subscriptions.push(
    vscode.workspace.onDidRenameFiles((e) => {
      for (const file of e.files) {
        const oldKey = file.oldUri.toString();
        if (artifacts.has(oldKey)) artifacts.delete(oldKey);
      }
    }),
  );

  /* Compile + open the midnight IR in a side panel. */
  context.subscriptions.push(
    vscode.commands.registerCommand('cabol.showGeneratedMidnight', async (arg) => {
      const sourceUri = resolveSourceUri(arg);
      if (!sourceUri) {
        vscode.window.showInformationMessage(
          'cabol.showGeneratedMidnight: active editor must be a CABOL, PasCard, AdaBasic, CardaLog, or Karda file',
        );
        return;
      }
      await compileAndShow(sourceUri, 'midnightIr');
    }),
  );

  /* Client-side target of the server's "Show generated Midnight"
     code lens — the lens carries the compileToMidnight command id
     with the document URI as its argument. Forwarding through the
     view keeps one compile path for palette, title menu and lens. */
  context.subscriptions.push(
    vscode.commands.registerCommand('cabol.compileToMidnight', async (arg) => {
      const sourceUri = resolveSourceUri(arg);
      if (!sourceUri) return;
      await compileAndShow(sourceUri, 'midnightIr');
    }),
  );

  /* Quick-pick over every artifact the backend produced (ABI,
     preview summary, proof plan, direct-ZKIR stages, …). */
  context.subscriptions.push(
    vscode.commands.registerCommand(
      'cabol.showGeneratedMidnightArtifact',
      async (arg) => {
        const sourceUri = resolveSourceUri(arg);
        if (!sourceUri) {
          vscode.window.showInformationMessage(
            'cabol.showGeneratedMidnightArtifact: active editor must be a CABOL, PasCard, AdaBasic, CardaLog, or Karda file',
          );
          return;
        }
        const sourceKey = sourceUri.toString();
        let art = artifacts.get(sourceKey);
        if (!art) art = await compileAndCache(sourceUri, { silent: false });
        if (!art) return;
        const picked = await vscode.window.showQuickPick(
          art.entries.map((e) => ({ label: e.label, description: e.key })),
          { placeHolder: 'Midnight artifact to open' },
        );
        if (!picked) return;
        const entry = art.entries.find((e) => e.label === picked.label);
        if (!entry) return;
        const uri = makeMidnightUri(sourceUri, entry.key);
        provider.refresh(uri);
        const doc = await vscode.workspace.openTextDocument(uri);
        await vscode.languages.setTextDocumentLanguage(doc, entry.language);
        await vscode.window.showTextDocument(doc, {
          viewColumn: vscode.ViewColumn.Beside,
          preview: false,
          preserveFocus: false,
        });
      },
    ),
  );

  /* Re-compile silently when the underlying CABOL source changes
     AND a Midnight view is open for it. Refreshes every open
     artifact document for the source. */
  context.subscriptions.push(
    vscode.workspace.onDidSaveTextDocument(async (doc) => {
      if (!SOURCE_LANGUAGE_IDS.has(doc.languageId)) return;
      const sourceKey = doc.uri.toString();
      if (!artifacts.has(sourceKey)) return;
      const art = await compileAndCache(doc.uri, { silent: true });
      if (!art) return;
      for (const entry of art.entries) {
        provider.refresh(makeMidnightUri(doc.uri, entry.key));
      }
    }),
  );

  /* Reverse hover: in the Midnight IR view, hovering shows the
     source location and the CABOL line that produced it. Reads from
     the cached spans so it's cheap. */
  context.subscriptions.push(
    vscode.languages.registerHoverProvider(
      { scheme: 'cabol-midnight' },
      {
        async provideHover(doc, pos) {
          if (!isIrDocument(doc)) return;
          const sourceKey = decodeURIComponent(doc.uri.query);
          const art = artifacts.get(sourceKey);
          if (!art) return;
          const seg = lookupSpan(art.spans, pos.line, pos.character);
          if (!seg) return;
          const sourceUri = vscode.Uri.parse(sourceKey);
          let sourceLine = '';
          let sourceLanguage = 'cabol';
          try {
            const sourceDoc = await vscode.workspace.openTextDocument(sourceUri);
            sourceLanguage = sourceDoc.languageId;
            const lineIdx = seg.span.lineStart - 1;
            if (lineIdx >= 0 && lineIdx < sourceDoc.lineCount) {
              sourceLine = sourceDoc.lineAt(lineIdx).text;
            }
          } catch {
            /* document unreadable — fall through with empty preview */
          }
          const md = new vscode.MarkdownString();
          md.isTrusted = true;
          md.appendMarkdown(
            `**Source:** \`${sourceUri.path.split('/').pop()}:${seg.span.lineStart}:${seg.span.colStart + 1}\`\n\n`,
          );
          if (sourceLine !== '') {
            md.appendCodeblock(sourceLine, sourceLanguage);
          }
          return new vscode.Hover(md);
        },
      },
    ),
  );

  /* Selection sync. Midnight IR → source is always on (the primary
     mode of the view). Source → Midnight IR is opt-in via
     [cabol.midnightView.sourceToMidnightSync] because moving the
     cursor in a source file would otherwise re-scroll the IR on
     every keystroke. */
  context.subscriptions.push(
    vscode.window.onDidChangeTextEditorSelection(async (e) => {
      const doc = e.textEditor.document;

      // ── Midnight IR → source ──────────────────────────────────────
      if (isIrDocument(doc)) {
        const sourceKey = decodeURIComponent(doc.uri.query);
        const art = artifacts.get(sourceKey);
        if (!art) return;
        const pos = e.textEditor.selection.active;
        const seg = lookupSpan(art.spans, pos.line, pos.character);
        if (!seg) return;
        const sourceUri = vscode.Uri.parse(sourceKey);
        const sourceDoc = await vscode.workspace.openTextDocument(sourceUri);
        const sourceEditor = vscode.window.visibleTextEditors.find(
          (ed) => ed.document.uri.toString() === sourceKey,
        );
        // Spans: lines 1-based, columns 0-based; clamp so a
        // zero/short span still selects at least one character.
        const startLine = Math.max(0, seg.span.lineStart - 1);
        const startCol = Math.max(0, seg.span.colStart);
        const endLine = Math.max(startLine, seg.span.lineEnd - 1);
        const endCol = Math.max(startCol + 1, seg.span.colEnd);
        const range = new vscode.Range(startLine, startCol, endLine, endCol);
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

      // ── source → Midnight IR (opt-in) ─────────────────────────────
      if (doc.uri.scheme !== 'file' || !SOURCE_LANGUAGE_IDS.has(doc.languageId)) return;
      const enabled = vscode.workspace
        .getConfiguration('cabol')
        .get<boolean>('midnightView.sourceToMidnightSync', false);
      if (!enabled) return;
      const sourceKey = doc.uri.toString();
      const art = artifacts.get(sourceKey);
      if (!art) return;
      const irUri = makeMidnightUri(doc.uri, 'midnightIr');
      const irEditor = vscode.window.visibleTextEditors.find(
        (ed) => ed.document.uri.toString() === irUri.toString(),
      );
      if (!irEditor) return;
      const pos = e.textEditor.selection.active;
      const seg = lookupSpanBySource(art.spans, pos.line + 1);
      if (!seg) return;
      const irRange = new vscode.Range(
        seg.genLine,
        seg.genCol,
        seg.genLine,
        seg.genCol + '"location"'.length,
      );
      irEditor.revealRange(
        irRange,
        vscode.TextEditorRevealType.InCenterIfOutsideViewport,
      );
      irEditor.selection = new vscode.Selection(irRange.start, irRange.end);
    }),
  );
}
