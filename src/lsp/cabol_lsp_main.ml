(* Main entry point for CABOL LSP server *)

let () =
  Printexc.record_backtrace true;
  try
    Cabol_lsp.Lsp_logger.log "CABOL LSP Main starting";
    (* Create LSP server instance *)
    let server = new Cabol_lsp.Cabol_lsp_server.cabol_lsp_server in
    
    (* Run on stdio *)
    Cabol_lsp.Lsp_logger.log "Starting JSON-RPC on stdio";
    
    (* Create JSON-RPC server instance *)
    let module J = Linol_lwt.Jsonrpc2 in
    let env = () in (* Lwt uses unit for env *)
    let jsonrpc_server = J.create_stdio ~env (server :> J.server) in
    
    (* Define shutdown condition *)
    let shutdown () = server#get_status = `ReceivedExit in
    
    Cabol_lsp.Lsp_logger.log "Running server loop";
    
    (* Run the server *)
    Linol_lwt.run (J.run ~shutdown jsonrpc_server);
    
    Cabol_lsp.Lsp_logger.log "LSP Main exiting normally"
  with exn ->
    Cabol_lsp.Lsp_logger.log (Printf.sprintf "Fatal error: %s" (Printexc.to_string exn));
    Cabol_lsp.Lsp_logger.log (Printf.sprintf "Backtrace: %s" (Printexc.get_backtrace ()));
    exit 1