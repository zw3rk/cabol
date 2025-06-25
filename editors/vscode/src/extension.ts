import * as vscode from 'vscode';
import * as path from 'path';
import { 
    LanguageClient,
    LanguageClientOptions,
    ServerOptions,
    TransportKind 
} from 'vscode-languageclient/node';

let client: LanguageClient;

export async function activate(context: vscode.ExtensionContext) {
    const outputChannel = vscode.window.createOutputChannel('CABOL Language Server');
    
    // Get the server path from configuration
    const config = vscode.workspace.getConfiguration('cabol');
    let serverPath = config.get<string>('server.path', 'cabol-lsp');
    
    // If it's a relative path, resolve it relative to the workspace
    if (!path.isAbsolute(serverPath)) {
        // First try to find it in the workspace
        const workspaceFolders = vscode.workspace.workspaceFolders;
        if (workspaceFolders && workspaceFolders.length > 0) {
            const workspacePath = workspaceFolders[0].uri.fsPath;
            const possiblePaths = [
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
                } catch {
                    // Path doesn't exist, try next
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
    
    // Client options
    const clientOptions: LanguageClientOptions = {
        documentSelector: [{ scheme: 'file', language: 'cabol' }],
        outputChannel: outputChannel,
        traceOutputChannel: outputChannel
    };
    
    // Create and start the language client
    client = new LanguageClient(
        'cabol-lsp',
        'CABOL Language Server',
        serverOptions,
        clientOptions
    );
    
    try {
        await client.start();
        outputChannel.appendLine('CABOL Language Server started successfully');
    } catch (error) {
        outputChannel.appendLine(`Failed to start CABOL Language Server: ${error}`);
        vscode.window.showErrorMessage(
            `Failed to start CABOL Language Server. Please ensure cabol-lsp is installed and in your PATH.`
        );
    }
}

export function deactivate(): Thenable<void> | undefined {
    if (!client) {
        return undefined;
    }
    return client.stop();
}