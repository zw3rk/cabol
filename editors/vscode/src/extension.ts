import * as vscode from 'vscode';
import * as path from 'path';
import {
    LanguageClient,
    LanguageClientOptions,
    ServerOptions,
    TransportKind
} from 'vscode-languageclient/node';
import { registerUplcView } from './uplcView';
import { registerMidnightView } from './midnightView';

let client: LanguageClient;
let statusBarItem: vscode.StatusBarItem;

export async function activate(context: vscode.ExtensionContext) {
    const outputChannel = vscode.window.createOutputChannel('CABOL Language Server');
    outputChannel.show(true); // Show the output channel immediately
    outputChannel.appendLine('CABOL extension activating...');
    
    // Create status bar item
    statusBarItem = vscode.window.createStatusBarItem(vscode.StatusBarAlignment.Right, 100);
    statusBarItem.text = '$(sync~spin) CABOL LSP: Starting...';
    statusBarItem.show();
    context.subscriptions.push(statusBarItem);
    
    // Register command to show output
    context.subscriptions.push(
        vscode.commands.registerCommand('cabol.showOutput', () => {
            outputChannel.show(true);
        })
    );
    
    // Get the server path from configuration
    const config = vscode.workspace.getConfiguration('cabol');
    let serverPath = config.get<string>('server.path', 'cabol-lsp');
    outputChannel.appendLine(`Initial server path: ${serverPath}`);
    
    // If it's a relative path, resolve it relative to the workspace
    if (!path.isAbsolute(serverPath)) {
        // First try to find it in the workspace
        const workspaceFolders = vscode.workspace.workspaceFolders;
        if (workspaceFolders && workspaceFolders.length > 0) {
            const workspacePath = workspaceFolders[0].uri.fsPath;
            const possiblePaths = [
                path.join(context.extensionPath, 'cabol-lsp-wrapper.sh'),
                path.join(workspacePath, '_build', 'default', 'src', 'lsp', 'cabol_lsp_main.exe'),
                path.join(workspacePath, '_build', 'install', 'default', 'bin', 'cabol-lsp'),
                serverPath // Fall back to PATH
            ];
            
            // Find the first existing path
            for (const p of possiblePaths) {
                try {
                    await vscode.workspace.fs.stat(vscode.Uri.file(p));
                    serverPath = p;
                    outputChannel.appendLine(`Found CABOL LSP server at: ${serverPath}`);
                    break;
                } catch (e) {
                    // Path doesn't exist, try next
                    outputChannel.appendLine(`Path not found: ${p}`);
                }
            }
        }
    }
    
    // Server options
    const serverOptions: ServerOptions = {
        command: serverPath,
        args: [],
        transport: TransportKind.stdio,
        options: {
            env: process.env
        }
    };
    
    // Forward the user's CABOL settings to the server. The server
    // reads these once at initialize; on changes we prompt for a
    // window reload (a lightweight LSP restart isn't exposed by
    // vscode-languageclient pre-v9).
    const cfg = vscode.workspace.getConfiguration('cabol');
    const initializationOptions = {
        inlayHints: {
            pic: cfg.get<boolean>('inlayHints.pic', true),
            encoding: cfg.get<boolean>('inlayHints.encoding', true),
            fieldIndex: cfg.get<boolean>('inlayHints.fieldIndex', true),
        },
        codeLens: {
            showGeneratedUplc: cfg.get<boolean>('codeLens.showGeneratedUplc', true),
        },
    };

    // Client options — one unified cabol-lsp server serves all five
    // languages; the server dispatches by languageId/extension.
    const clientOptions: LanguageClientOptions = {
        documentSelector: [
            { scheme: 'file', language: 'cabol' },
            { scheme: 'file', language: 'pascard' },
            { scheme: 'file', language: 'adabasic' },
            { scheme: 'file', language: 'cardalog' },
            { scheme: 'file', language: 'karda' },
        ],
        outputChannel: outputChannel,
        traceOutputChannel: outputChannel,
        synchronize: {
            fileEvents: vscode.workspace.createFileSystemWatcher('**/*.{cabol,pascard,abas,clog,karda}')
        },
        initializationOptions,
    };

    // When the user changes any of our knobs, prompt to reload.
    context.subscriptions.push(
        vscode.workspace.onDidChangeConfiguration((e) => {
            if (
                e.affectsConfiguration('cabol.inlayHints') ||
                e.affectsConfiguration('cabol.codeLens')
            ) {
                vscode.window.showInformationMessage(
                    'CABOL: reload window to apply LSP setting changes.',
                    'Reload',
                ).then((choice) => {
                    if (choice === 'Reload') {
                        vscode.commands.executeCommand('workbench.action.reloadWindow');
                    }
                });
            }
        }),
    );
    
    // Create and start the language client
    outputChannel.appendLine(`Starting LSP client with server: ${serverPath}`);
    client = new LanguageClient(
        'cabol-lsp',
        'CABOL Language Server',
        serverOptions,
        clientOptions
    );
    
    try {
        await client.start();
        outputChannel.appendLine('CABOL Language Server started successfully');
        statusBarItem.text = '$(check) CABOL LSP: Ready';
        statusBarItem.tooltip = `LSP running: ${serverPath}`;
        // Wire the "Show Generated UPLC" command + virtual-document
        // provider + selection sync. Registration is gated on a
        // successful LSP start because all of it relies on the
        // workspace/executeCommand round-trip.
        registerUplcView(context, client, outputChannel);
        // Same wiring for the Midnight target: virtual-document
        // provider over the compileToMidnight artifact set, with
        // click-through driven by midnight-ir "location" spans.
        registerMidnightView(context, client, outputChannel);
    } catch (error) {
        outputChannel.appendLine(`Failed to start CABOL Language Server: ${error}`);
        statusBarItem.text = '$(error) CABOL LSP: Failed';
        statusBarItem.tooltip = `Failed to start: ${error}`;
        vscode.window.showErrorMessage(
            `Failed to start CABOL Language Server. Check the Output panel for details.`
        );
    }
}

export function deactivate(): Thenable<void> | undefined {
    if (!client) {
        return undefined;
    }
    return client.stop();
}