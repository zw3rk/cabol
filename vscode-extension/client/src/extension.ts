import * as path from 'path';
import * as vscode from 'vscode';
import {
    LanguageClient,
    LanguageClientOptions,
    ServerOptions,
    TransportKind
} from 'vscode-languageclient/node';

let client: LanguageClient;

export function activate(context: vscode.ExtensionContext) {
    console.log('CABOL Language Support is now active!');

    // Register the restart command
    const restartCommand = vscode.commands.registerCommand('cabol.restart', () => {
        if (client) {
            client.stop().then(() => {
                startLanguageServer(context);
            });
        }
    });
    context.subscriptions.push(restartCommand);

    // Start the language server
    startLanguageServer(context);
}

function startLanguageServer(context: vscode.ExtensionContext) {
    // The server is implemented in node
    const serverModule = context.asAbsolutePath(
        path.join('..', 'server', 'out', 'server.js')
    );

    // Check if user has provided a custom server path
    const customServerPath = vscode.workspace.getConfiguration('cabol').get<string>('serverPath');
    
    // The debug options for the server
    const debugOptions = { execArgv: ['--nolazy', '--inspect=6009'] };

    // If running the server is not in the same process as the extension,
    // we need to use the path to the server module
    let serverOptions: ServerOptions;
    
    if (customServerPath && customServerPath.length > 0) {
        // Use custom server path
        serverOptions = {
            run: { command: customServerPath },
            debug: { command: customServerPath, args: ['--debug'] }
        };
    } else {
        // Use bundled TypeScript server
        serverOptions = {
            run: { module: serverModule, transport: TransportKind.ipc },
            debug: {
                module: serverModule,
                transport: TransportKind.ipc,
                options: debugOptions
            }
        };
    }

    // Options to control the language client
    const clientOptions: LanguageClientOptions = {
        // Register the server for CABOL documents
        documentSelector: [
            { scheme: 'file', language: 'cabol' },
            { scheme: 'untitled', language: 'cabol' }
        ],
        synchronize: {
            // Notify the server about file changes to '.cabol' files contained in the workspace
            fileEvents: vscode.workspace.createFileSystemWatcher('**/*.{cabol,cbl}')
        },
        // Output channel for LSP logging
        outputChannelName: 'CABOL Language Server',
        // Trace communications between client and server
        traceOutputChannelName: 'CABOL Language Server Trace'
    };

    // Create the language client and start the client.
    client = new LanguageClient(
        'cabol',
        'CABOL Language Server',
        serverOptions,
        clientOptions
    );

    // Start the client. This will also launch the server
    client.start();

    // Register additional features
    registerCodeLens(context);
    registerHoverProvider(context);
}

function registerCodeLens(context: vscode.ExtensionContext) {
    const codeLensProvider = new CabolCodeLensProvider();
    const codeLensProviderDisposable = vscode.languages.registerCodeLensProvider(
        { language: 'cabol' },
        codeLensProvider
    );
    context.subscriptions.push(codeLensProviderDisposable);
}

function registerHoverProvider(context: vscode.ExtensionContext) {
    const hoverProvider = vscode.languages.registerHoverProvider('cabol', {
        provideHover(document, position, token) {
            const range = document.getWordRangeAtPosition(position);
            const word = document.getText(range);

            // Provide hover information for CABOL keywords
            const hoverInfo = getHoverInfo(word);
            if (hoverInfo) {
                return new vscode.Hover(hoverInfo);
            }

            return null;
        }
    });
    context.subscriptions.push(hoverProvider);
}

class CabolCodeLensProvider implements vscode.CodeLensProvider {
    provideCodeLenses(document: vscode.TextDocument, token: vscode.CancellationToken): vscode.CodeLens[] {
        const codeLenses: vscode.CodeLens[] = [];
        const text = document.getText();
        
        // Find CONTRACT-ID, POLICY-ID, or FUNCTION-ID
        const idPattern = /^\s*(CONTRACT-ID|POLICY-ID|FUNCTION-ID)\.\s*(\S+)\./gm;
        let match;
        
        while ((match = idPattern.exec(text)) !== null) {
            const line = document.positionAt(match.index).line;
            const range = new vscode.Range(line, 0, line, 0);
            const command: vscode.Command = {
                title: `${match[1]}: ${match[2]}`,
                command: '',
                arguments: []
            };
            codeLenses.push(new vscode.CodeLens(range, command));
        }
        
        return codeLenses;
    }
}

function getHoverInfo(word: string): vscode.MarkdownString | null {
    const hoverData: { [key: string]: string } = {
        'CONTRACT': 'Defines a CABOL smart contract that validates transactions',
        'POLICY': 'Defines a CABOL minting policy for creating tokens',
        'FUNCTION': 'Defines a reusable CABOL function',
        'VALIDATE': 'Validates a condition; transaction fails if condition is false',
        'REJECT': 'Explicitly rejects a transaction with a reason',
        'SHA2_256': 'Computes SHA2-256 hash of input data',
        'BLAKE2B_256': 'Computes BLAKE2B-256 hash of input data',
        'VERIFY_ED25519_SIGNATURE': 'Verifies an Ed25519 signature',
        'PIC': 'PICTURE clause defines the data format',
        'COMP-5': 'Binary integer representation',
        'OCCURS': 'Defines an array with specified number of elements'
    };

    const info = hoverData[word.toUpperCase()];
    if (info) {
        const md = new vscode.MarkdownString();
        md.appendCodeblock(word, 'cabol');
        md.appendText(info);
        return md;
    }

    return null;
}

export function deactivate(): Thenable<void> | undefined {
    if (!client) {
        return undefined;
    }
    return client.stop();
}