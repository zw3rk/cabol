import {
    createConnection,
    TextDocuments,
    Diagnostic,
    DiagnosticSeverity,
    ProposedFeatures,
    InitializeParams,
    InitializeResult,
    TextDocumentPositionParams,
    CompletionItem,
    CompletionItemKind,
    TextDocumentSyncKind,
    MarkupKind,
    Position,
    Range,
    DocumentSymbol,
    SymbolKind,
    DefinitionParams,
    Definition,
    Location,
    Hover,
    HoverParams
} from 'vscode-languageserver/node';

import {
    TextDocument
} from 'vscode-languageserver-textdocument';

import { spawn } from 'child_process';
import * as path from 'path';

// Create a connection for the server
const connection = createConnection(ProposedFeatures.all);

// Create a simple text document manager
const documents: TextDocuments<TextDocument> = new TextDocuments(TextDocument);

let hasConfigurationCapability = false;
let hasWorkspaceFolderCapability = false;
let hasDiagnosticRelatedInformationCapability = false;

// Path to the CABOL compiler (can be configured)
let cabolCompilerPath = 'cabol';

connection.onInitialize((params: InitializeParams) => {
    const capabilities = params.capabilities;

    // Does the client support the `workspace/configuration` request?
    hasConfigurationCapability = !!(
        capabilities.workspace && !!capabilities.workspace.configuration
    );
    hasWorkspaceFolderCapability = !!(
        capabilities.workspace && !!capabilities.workspace.workspaceFolders
    );
    hasDiagnosticRelatedInformationCapability = !!(
        capabilities.textDocument &&
        capabilities.textDocument.publishDiagnostics &&
        capabilities.textDocument.publishDiagnostics.relatedInformation
    );

    const result: InitializeResult = {
        capabilities: {
            textDocumentSync: TextDocumentSyncKind.Incremental,
            completionProvider: {
                resolveProvider: true,
                triggerCharacters: ['.', ' ']
            },
            hoverProvider: true,
            documentSymbolProvider: true,
            definitionProvider: true
        }
    };

    if (hasWorkspaceFolderCapability) {
        result.capabilities.workspace = {
            workspaceFolders: {
                supported: true
            }
        };
    }

    return result;
});

connection.onInitialized(() => {
    if (hasConfigurationCapability) {
        // Register for all configuration changes
        connection.client.register('workspace/didChangeConfiguration', {
            section: 'cabol'
        });
    }
});

// The global settings, used when the `workspace/configuration` request is not supported by the client
interface CabolSettings {
    maxNumberOfProblems: number;
    serverPath?: string;
}

// The global settings
const defaultSettings: CabolSettings = { maxNumberOfProblems: 100 };
let globalSettings: CabolSettings = defaultSettings;

// Cache the settings of all open documents
const documentSettings: Map<string, Thenable<CabolSettings>> = new Map();

connection.onDidChangeConfiguration(change => {
    if (hasConfigurationCapability) {
        // Reset all cached document settings
        documentSettings.clear();
    } else {
        globalSettings = <CabolSettings>(
            (change.settings.cabol || defaultSettings)
        );
    }

    // Revalidate all open text documents
    documents.all().forEach(validateTextDocument);
});

function getDocumentSettings(resource: string): Thenable<CabolSettings> {
    if (!hasConfigurationCapability) {
        return Promise.resolve(globalSettings);
    }
    let result = documentSettings.get(resource);
    if (!result) {
        result = connection.workspace.getConfiguration({
            scopeUri: resource,
            section: 'cabol'
        });
        documentSettings.set(resource, result);
    }
    return result;
}

// Only keep settings for open documents
documents.onDidClose(e => {
    documentSettings.delete(e.document.uri);
});

// The content of a text document has changed
documents.onDidChangeContent(change => {
    validateTextDocument(change.document);
});

async function validateTextDocument(textDocument: TextDocument): Promise<void> {
    const settings = await getDocumentSettings(textDocument.uri);
    const text = textDocument.getText();
    const diagnostics: Diagnostic[] = [];

    // Basic syntax validation
    validateSyntax(text, textDocument, diagnostics, settings.maxNumberOfProblems);

    // Send diagnostics
    connection.sendDiagnostics({ uri: textDocument.uri, diagnostics });
}

function validateSyntax(text: string, textDocument: TextDocument, diagnostics: Diagnostic[], maxProblems: number) {
    const lines = text.split(/\r?\n/);
    let problemCount = 0;
    let inDivision = '';
    let expectingDot = false;

    for (let i = 0; i < lines.length && problemCount < maxProblems; i++) {
        const line = lines[i];
        const trimmedLine = line.trim();

        // Skip empty lines and comments
        if (trimmedLine === '' || trimmedLine.startsWith('*') || trimmedLine.startsWith('--')) {
            continue;
        }

        // Check for missing period
        if (expectingDot && !line.endsWith('.')) {
            const diagnostic: Diagnostic = {
                severity: DiagnosticSeverity.Error,
                range: {
                    start: { line: i, character: line.length },
                    end: { line: i, character: line.length }
                },
                message: 'Missing period at end of statement',
                source: 'cabol'
            };
            diagnostics.push(diagnostic);
            problemCount++;
        }

        // Check division declarations
        if (trimmedLine.match(/^(IDENTIFICATION|ENVIRONMENT|DATA|PROCEDURE)\s+DIVISION/)) {
            inDivision = trimmedLine.split(' ')[0];
            expectingDot = true;
        }

        // Check for contract/policy/function end
        if (trimmedLine.match(/^END\s+(CONTRACT|POLICY|FUNCTION)/)) {
            const parts = trimmedLine.split(/\s+/);
            if (parts.length < 3) {
                const diagnostic: Diagnostic = {
                    severity: DiagnosticSeverity.Error,
                    range: Range.create(i, 0, i, line.length),
                    message: `${parts[1]} name required after END ${parts[1]}`,
                    source: 'cabol'
                };
                diagnostics.push(diagnostic);
                problemCount++;
            }
        }

        // Check for unmatched IF/END-IF
        if (trimmedLine.startsWith('IF ')) {
            // Simple check - in real implementation, track nesting
            let foundEndIf = false;
            for (let j = i + 1; j < lines.length; j++) {
                if (lines[j].trim().startsWith('END-IF')) {
                    foundEndIf = true;
                    break;
                }
            }
            if (!foundEndIf) {
                const diagnostic: Diagnostic = {
                    severity: DiagnosticSeverity.Error,
                    range: Range.create(i, 0, i, 2),
                    message: 'IF without matching END-IF',
                    source: 'cabol'
                };
                diagnostics.push(diagnostic);
                problemCount++;
            }
        }

        // Check picture clauses
        const picMatch = line.match(/PIC(?:TURE)?\s+([^\s.]+)/);
        if (picMatch) {
            const pictureString = picMatch[1];
            if (!isValidPictureString(pictureString)) {
                const diagnostic: Diagnostic = {
                    severity: DiagnosticSeverity.Warning,
                    range: Range.create(i, picMatch.index!, i, picMatch.index! + picMatch[0].length),
                    message: `Invalid PICTURE string: ${pictureString}`,
                    source: 'cabol'
                };
                diagnostics.push(diagnostic);
                problemCount++;
            }
        }
    }
}

function isValidPictureString(pic: string): boolean {
    // Basic validation for PICTURE strings
    const validChars = /^[X9SVPZ.,\-+$()]+$/;
    return validChars.test(pic);
}

// Provide completion items
connection.onCompletion(
    (_textDocumentPosition: TextDocumentPositionParams): CompletionItem[] => {
        // Basic completions for CABOL keywords
        return [
            // Divisions
            {
                label: 'IDENTIFICATION DIVISION',
                kind: CompletionItemKind.Keyword,
                detail: 'Start of identification division',
                documentation: 'Contains program identification information'
            },
            {
                label: 'ENVIRONMENT DIVISION',
                kind: CompletionItemKind.Keyword,
                detail: 'Start of environment division',
                documentation: 'Contains environment configuration'
            },
            {
                label: 'DATA DIVISION',
                kind: CompletionItemKind.Keyword,
                detail: 'Start of data division',
                documentation: 'Contains data definitions'
            },
            {
                label: 'PROCEDURE DIVISION',
                kind: CompletionItemKind.Keyword,
                detail: 'Start of procedure division',
                documentation: 'Contains the program logic'
            },
            // Control structures
            {
                label: 'IF',
                kind: CompletionItemKind.Keyword,
                insertText: 'IF ${1:condition}\n    ${2:statements}\nEND-IF',
                insertTextFormat: 2, // Snippet
                detail: 'Conditional statement'
            },
            {
                label: 'PERFORM',
                kind: CompletionItemKind.Keyword,
                insertText: 'PERFORM ${1:procedure-name}',
                insertTextFormat: 2,
                detail: 'Execute a procedure'
            },
            {
                label: 'VALIDATE',
                kind: CompletionItemKind.Keyword,
                detail: 'Validation statement',
                documentation: 'Validates a condition in the smart contract'
            },
            {
                label: 'REJECT TRANSACTION',
                kind: CompletionItemKind.Keyword,
                insertText: 'REJECT TRANSACTION BECAUSE "${1:reason}"',
                insertTextFormat: 2,
                detail: 'Reject the transaction'
            },
            // Built-in functions
            {
                label: 'SHA2_256',
                kind: CompletionItemKind.Function,
                detail: 'SHA2-256 hash function',
                documentation: 'Computes SHA2-256 hash of input data'
            },
            {
                label: 'BLAKE2B_256',
                kind: CompletionItemKind.Function,
                detail: 'BLAKE2B-256 hash function',
                documentation: 'Computes BLAKE2B-256 hash of input data'
            },
            {
                label: 'VERIFY_ED25519_SIGNATURE',
                kind: CompletionItemKind.Function,
                detail: 'Ed25519 signature verification',
                documentation: 'Verifies an Ed25519 signature'
            },
            // Data types
            {
                label: 'PIC X',
                kind: CompletionItemKind.Snippet,
                insertText: 'PIC X(${1:size})',
                insertTextFormat: 2,
                detail: 'Character string'
            },
            {
                label: 'PIC 9',
                kind: CompletionItemKind.Snippet,
                insertText: 'PIC 9(${1:size})',
                insertTextFormat: 2,
                detail: 'Numeric field'
            },
            {
                label: 'PIC S9',
                kind: CompletionItemKind.Snippet,
                insertText: 'PIC S9(${1:size}) COMP-5',
                insertTextFormat: 2,
                detail: 'Signed binary integer'
            }
        ];
    }
);

// Provide hover information
connection.onHover(
    async (params: HoverParams): Promise<Hover | null> => {
        const document = documents.get(params.textDocument.uri);
        if (!document) {
            return null;
        }

        const position = params.position;
        const line = document.getText(Range.create(position.line, 0, position.line + 1, 0));
        const wordRange = getWordRangeAtPosition(line, position.character);
        
        if (!wordRange) {
            return null;
        }

        const word = line.substring(wordRange.start, wordRange.end).toUpperCase();
        const hoverInfo = getHoverInfo(word);

        if (hoverInfo) {
            return {
                contents: {
                    kind: MarkupKind.Markdown,
                    value: hoverInfo
                },
                range: Range.create(
                    position.line,
                    wordRange.start,
                    position.line,
                    wordRange.end
                )
            };
        }

        return null;
    }
);

function getWordRangeAtPosition(line: string, position: number): { start: number; end: number } | null {
    // Find word boundaries
    const wordPattern = /[A-Z0-9_-]+/gi;
    let match;
    
    while ((match = wordPattern.exec(line)) !== null) {
        if (match.index <= position && position <= match.index + match[0].length) {
            return {
                start: match.index,
                end: match.index + match[0].length
            };
        }
    }
    
    return null;
}

function getHoverInfo(word: string): string | null {
    const hoverData: { [key: string]: string } = {
        'CONTRACT': '**CONTRACT**\\n\\nDefines a CABOL smart contract that validates transactions on the Cardano blockchain.',
        'POLICY': '**POLICY**\\n\\nDefines a CABOL minting policy for creating and burning tokens.',
        'FUNCTION': '**FUNCTION**\\n\\nDefines a reusable CABOL function that can be called from contracts or policies.',
        'VALIDATE': '**VALIDATE**\\n\\nValidates a condition. The transaction fails if the condition is false.\\n\\nExamples:\\n- `VALIDATE SIGNATURE OF owner`\\n- `VALIDATE TIME-RANGE IS AFTER deadline`',
        'REJECT': '**REJECT**\\n\\nExplicitly rejects a transaction with a reason.\\n\\nExample: `REJECT TRANSACTION BECAUSE "Invalid signature"`',
        'SHA2_256': '**SHA2_256**\\n\\nComputes SHA2-256 hash of input data.\\n\\nReturns: 32-byte hash',
        'BLAKE2B_256': '**BLAKE2B_256**\\n\\nComputes BLAKE2B-256 hash of input data.\\n\\nReturns: 32-byte hash',
        'VERIFY_ED25519_SIGNATURE': '**VERIFY_ED25519_SIGNATURE**\\n\\nVerifies an Ed25519 signature.\\n\\nParameters:\\n- Public key (32 bytes)\\n- Message\\n- Signature (64 bytes)\\n\\nReturns: BOOLEAN',
        'PIC': '**PICTURE clause**\\n\\nDefines the data format:\\n- `X` - Any character\\n- `9` - Numeric digit\\n- `S` - Sign\\n- `V` - Decimal point\\n- `.` - Decimal point (inserted)\\n- `,` - Comma (inserted)',
        'COMP-5': '**COMP-5**\\n\\nBinary integer representation. Most efficient for numeric computations.',
        'OCCURS': '**OCCURS**\\n\\nDefines an array with specified number of elements.\\n\\nExample: `OCCURS 10 TIMES`'
    };

    return hoverData[word] || null;
}

// Provide document symbols (outline)
connection.onDocumentSymbol(
    async (params): Promise<DocumentSymbol[]> => {
        const document = documents.get(params.textDocument.uri);
        if (!document) {
            return [];
        }

        const text = document.getText();
        const symbols: DocumentSymbol[] = [];
        const lines = text.split(/\r?\n/);

        let currentDivision: DocumentSymbol | null = null;
        let currentSection: DocumentSymbol | null = null;

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            const trimmedLine = line.trim();

            // Match divisions
            const divisionMatch = trimmedLine.match(/^(IDENTIFICATION|ENVIRONMENT|DATA|PROCEDURE)\s+DIVISION/);
            if (divisionMatch) {
                currentDivision = {
                    name: divisionMatch[0],
                    kind: SymbolKind.Module,
                    range: Range.create(i, 0, i, line.length),
                    selectionRange: Range.create(i, 0, i, line.length),
                    children: []
                };
                symbols.push(currentDivision);
                currentSection = null;
            }

            // Match sections
            const sectionMatch = trimmedLine.match(/^(CONFIGURATION|LINKAGE|WORKING-STORAGE|LOCAL-STORAGE)\s+SECTION/);
            if (sectionMatch && currentDivision) {
                currentSection = {
                    name: sectionMatch[0],
                    kind: SymbolKind.Namespace,
                    range: Range.create(i, 0, i, line.length),
                    selectionRange: Range.create(i, 0, i, line.length),
                    children: []
                };
                currentDivision.children!.push(currentSection);
            }

            // Match data definitions
            const dataMatch = line.match(/^\s*(0[1-9]|[1-4][0-9]|77|88)\s+([A-Z][A-Z0-9-]*)/);
            if (dataMatch && (currentSection || currentDivision)) {
                const dataSymbol: DocumentSymbol = {
                    name: `${dataMatch[1]} ${dataMatch[2]}`,
                    kind: SymbolKind.Variable,
                    range: Range.create(i, 0, i, line.length),
                    selectionRange: Range.create(i, dataMatch.index!, i, dataMatch.index! + dataMatch[0].length)
                };
                
                if (currentSection) {
                    currentSection.children!.push(dataSymbol);
                } else if (currentDivision) {
                    currentDivision.children!.push(dataSymbol);
                }
            }

            // Match procedures/paragraphs
            const procMatch = line.match(/^([A-Z][A-Z0-9-]*)\s*\./);
            if (procMatch && currentDivision && currentDivision.name.includes('PROCEDURE')) {
                const procSymbol: DocumentSymbol = {
                    name: procMatch[1],
                    kind: SymbolKind.Function,
                    range: Range.create(i, 0, i, line.length),
                    selectionRange: Range.create(i, 0, i, procMatch[1].length)
                };
                currentDivision.children!.push(procSymbol);
            }
        }

        return symbols;
    }
);

// Make the text document manager listen on the connection
documents.listen(connection);

// Listen on the connection
connection.listen();