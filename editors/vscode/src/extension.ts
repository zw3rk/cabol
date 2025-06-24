import * as path from 'path';
import { workspace, ExtensionContext } from 'vscode';
import {
    LanguageClient,
    LanguageClientOptions,
    ServerOptions,
    TransportKind
} from 'vscode-languageclient/node';

let client: LanguageClient;

export function activate(context: ExtensionContext) {
    // Get the server path from configuration
    const serverPath = workspace.getConfiguration('cabol').get<string>('serverPath', 'cabol-lsp');
    
    // Server options
    const serverOptions: ServerOptions = {
        command: serverPath,
        args: [],
        transport: TransportKind.stdio
    };

    // Client options
    const clientOptions: LanguageClientOptions = {
        // Register the server for CABOL documents
        documentSelector: [{ scheme: 'file', language: 'cabol' }],
        synchronize: {
            // Notify the server about file changes to '.cabol' files in the workspace
            fileEvents: workspace.createFileSystemWatcher('**/*.{cabol,cbl}')
        }
    };

    // Create the language client and start it
    client = new LanguageClient(
        'cabol',
        'CABOL Language Server',
        serverOptions,
        clientOptions
    );

    // Start the client. This will also launch the server
    client.start();
}

export function deactivate(): Thenable<void> | undefined {
    if (!client) {
        return undefined;
    }
    return client.stop();
}