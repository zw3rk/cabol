(* Main entry point for CABOL LSP server *)

(* Create JSON-RPC handler *)
let create_jsonrpc_server server =
  let module J = Linol_lwt.Jsonrpc2 in
  let jsonrpc_server = J.create (server :> J.server) in
  jsonrpc_server

let () =
  Cabol_lsp.Lsp_logger.log "CABOL LSP Main starting";
  (* Create LSP server instance *)
  let server = new Cabol_lsp.Cabol_lsp_server.cabol_lsp_server in
  
  (* Create jsonrpc instance *)
  let jsonrpc = create_jsonrpc_server server in
  
  (* Run on stdio *)
  Cabol_lsp.Lsp_logger.log "Starting JSON-RPC on stdio";
  let () = Lwt_main.run (
    let ic = Lwt_io.stdin in
    let oc = Lwt_io.stdout in
    Cabol_lsp.Lsp_logger.log "Running JSON-RPC handler";
    let t = jsonrpc ~ic ~oc in
    Linol_lwt.Jsonrpc2.run t
  ) in
  Cabol_lsp.Lsp_logger.log "LSP Main exiting";
  ()