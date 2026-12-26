(* Main entry point for CABOL LSP server.

   Wave 5B 2c: Linol's read loop fails the whole process on any
   malformed frame (IO.fail on ParseError) and on undecodable
   notifications. To keep the server alive we fork a tiny sanitizing
   proxy that owns the real stdin/stdout: it validates Content-Length
   framing and JSON-RPC decode, answers malformed input with framed
   ParseError (-32700) / InvalidRequest (-32600) responses (or drops
   undecodable notifications), and forwards everything else verbatim
   to the Linol server child over pipes. Unrecoverable framing desync
   (bad headers/lengths) yields one ParseError and a clean shutdown. *)

let log_stderr msg =
  Printf.eprintf "[cabol-lsp-proxy] %s\n%!" msg

let frame_of_json (json : Yojson.Safe.t) : string =
  let body = Yojson.Safe.to_string json in
  Printf.sprintf "Content-Length: %d\r\n\r\n%s" (String.length body) body

let error_frame ?id code message =
  (* [id] is the exact JSON-RPC id value from the request — an
     integer OR a string (JSON-RPC 2.0 allows both) — echoed
     verbatim, never coerced through an OCaml [int]. *)
  let id_json = match id with Some i -> i | None -> `Null in
  frame_of_json
    (`Assoc
       [
         ("jsonrpc", `String "2.0");
         ("id", id_json);
         ( "error",
           `Assoc [ ("code", `Int code); ("message", `String message) ] );
       ])

(** The request's [id] as a verbatim JSON value: [`Int] and
    [`String] ids echo exactly; any other shape (missing, float,
    compound) yields [None] and the error answers with [null], per
    JSON-RPC 2.0 invalid-request handling. *)
let id_of_json json =
  match json with
  | `Assoc fields -> (
      match List.assoc_opt "id" fields with
      | Some (`Int _ as i) -> Some i
      | Some (`String _ as s) -> Some s
      | _ -> None)
  | _ -> None

(* Standard LSP request methods the server does NOT implement.
   Linol decodes these into typed [Client_request]s, so they reach
   [on_request_unhandled], whose superclass default fails — Linol
   maps any handler failure to InternalError (-32603). The proxy
   answers them here with Method not found (-32601), the correct
   code for "standard method, unsupported by this server". Keep in
   sync with the [on_req_*] handlers in [cabol_lsp_server]. *)
let unsupported_standard_methods =
  [
    "textDocument/declaration";
    "textDocument/typeDefinition";
    "textDocument/implementation";
    "textDocument/documentHighlight";
    "textDocument/prepareRename";
    "textDocument/selectionRange";
    "textDocument/prepareCallHierarchy";
    "textDocument/prepareTypeHierarchy";
    "callHierarchy/incomingCalls";
    "callHierarchy/outgoingCalls";
    "typeHierarchy/supertypes";
    "typeHierarchy/subtypes";
    "textDocument/documentLink";
    "documentLink/resolve";
    "textDocument/documentColor";
    "textDocument/colorPresentation";
    "textDocument/rangeFormatting";
    "textDocument/rangesFormatting";
    "textDocument/onTypeFormatting";
    "textDocument/moniker";
    "textDocument/linkedEditingRange";
    "textDocument/inlineValue";
    "textDocument/diagnostic";
    "workspace/diagnostic";
    "textDocument/semanticTokens/full/delta";
    "textDocument/semanticTokens/range";
    "workspace/workspaceFolders";
    "workspace/configuration";
    "workspace/symbolResolve";
  ]

(** Classify one client->server body. Returns [Forward] to pass the
    frame through untouched, or [Drop (Some frame)] to answer/drop. *)
let classify_body text : [ `Forward | `Drop of string option ] =
  match (try Ok (Yojson.Safe.from_string text) with _ -> Error ()) with
  | Error () -> `Drop (Some (error_frame (-32700) "Parse error"))
  | Ok json -> (
      let json =
        match json with
        | `Assoc fields ->
            `Assoc
              (List.map
                 (fun (k, v) ->
                   if k = "params" && v = `Null then (k, `Assoc []) else (k, v))
                 fields)
        | other -> other
      in
      let id = id_of_json json in
      match (try Ok (Jsonrpc.Packet.t_of_yojson json) with _ -> Error ()) with
      | Error () ->
          `Drop (Some (error_frame ?id (-32600) "Invalid Request"))
      | Ok (Jsonrpc.Packet.Request r) -> (
          match Lsp.Client_request.of_jsonrpc r with
          | Ok (Lsp.Client_request.E (Lsp.Client_request.UnknownRequest _)) ->
              (* Well-formed request, unrecognized method: JSON-RPC
                 -32601 (Method not found), NOT -32600. Answered
                 here so the exact id type/value echoes and the
                 server loop is never disturbed. *)
              `Drop (Some (error_frame ?id (-32601) "Method not found"))
          | Ok _ ->
              (* Known to the LSP library but not implemented by this
                 server: -32601 Method not found, NOT the -32603
                 InternalError Linol would produce from the unhandled
                 default. *)
              if List.mem r.Jsonrpc.Request.method_ unsupported_standard_methods
              then
                `Drop (Some (error_frame ?id (-32601) "Method not found"))
              else `Forward
          | Error _ ->
              (* Known method whose params do not decode: JSON-RPC
                 -32602 (Invalid params), NOT -32600 (Invalid Request
                 is for a malformed request envelope). *)
              `Drop (Some (error_frame ?id (-32602) "Invalid params")))
      | Ok (Jsonrpc.Packet.Notification n) -> (
          match Lsp.Client_notification.of_jsonrpc n with
          | Ok _ -> `Forward
          | Error _ -> `Drop None)
      | Ok (Jsonrpc.Packet.Response _) -> `Forward
      | Ok _ -> `Drop (Some (error_frame ?id (-32600) "Invalid Request")))

let write_all fd buf off len =
  let rec go off remaining =
    if remaining > 0 then
      let n = Unix.write fd buf off remaining in
      if n <= 0 then failwith "proxy write failed";
      go (off + n) (remaining - n)
  in
  go off len

(** Proxy loop (parent): client stdin -> validated -> server pipe;
    server pipe -> client stdout verbatim. [c2s] is the write end to
    the server, [s2c] the read end from the server. Returns when either
    side reaches EOF or framing desynchronizes. *)
let proxy_loop ~c2s ~s2c =
  let in_buf = Buffer.create 8192 in
  let out_pending = Buffer.create 8192 in
  let client_open = ref true in
  let server_open = ref true in
  let finished = ref false in
  let framing_dead = ref false in
  let find_sub buf needle =
    let hay = Buffer.contents buf in
    let hl = String.length hay and nl = String.length needle in
    let rec go i =
      if i + nl > hl then None
      else if String.sub hay i nl = needle then Some i
      else go (i + 1)
    in
    if hl >= nl then go 0 else None
  in
  let parse_header_len header =
    let lines = String.split_on_char '\n' header in
    let result = ref None in
    List.iter
      (fun line ->
        let line = String.trim line in
        match String.split_on_char ':' line with
        | k :: v :: _ ->
            if
              String.lowercase_ascii (String.trim k) = "content-length"
            then
              result :=
                (try Some (int_of_string (String.trim (String.concat ":" (v :: []))))
                 with _ -> None)
        | _ -> ())
      lines;
    !result
  in
  let process_buffered () =
    let rec loop () =
      if !framing_dead || not !client_open then ()
      else if Buffer.length in_buf = 0 then ()
      else
        let sep =
          match find_sub in_buf "\r\n\r\n" with
          | Some i -> Some (i, 4)
          | None -> (
              match find_sub in_buf "\n\n" with
              | Some i -> Some (i, 2)
              | None -> None)
        in
        (match sep with
         | None ->
             if Buffer.length in_buf > 65536 then (
               framing_dead := true;
               let resp = error_frame (-32700) "Parse error" in
               write_all Unix.stdout (Bytes.of_string resp) 0
                 (String.length resp))
         | Some (idx, sep_len) ->
             let header =
               String.sub (Buffer.contents in_buf) 0 idx
             in
             (match parse_header_len header with
              | Some len when len >= 0 && len <= 16 * 1024 * 1024 ->
                  let total = idx + sep_len + len in
                  if Buffer.length in_buf >= total then begin
                    let all = Buffer.contents in_buf in
                    let body = String.sub all (idx + sep_len) len in
                    Buffer.clear in_buf;
                    Buffer.add_string in_buf
                      (String.sub all total
                         (String.length all - total));
                    (match classify_body body with
                     | `Forward ->
                         let frame =
                           Printf.sprintf "Content-Length: %d\r\n\r\n%s"
                             len body
                         in
                         write_all c2s (Bytes.of_string frame) 0
                           (String.length frame)
                     | `Drop None -> ()
                     | `Drop (Some response) ->
                         write_all Unix.stdout (Bytes.of_string response) 0
                           (String.length response));
                    loop ()
                  end
              | _ ->
                  framing_dead := true;
                  let resp = error_frame (-32700) "Parse error" in
                  write_all Unix.stdout (Bytes.of_string resp) 0
                    (String.length resp)))
    in
    loop ()
  in
  let read_chunk fd =
    let buf = Bytes.create 65536 in
    match Unix.read fd buf 0 65536 with
    | 0 -> None
    | n -> Some (Bytes.to_string (Bytes.sub buf 0 n))
    | exception _ -> None
  in
  while not !finished do
    let fds =
      []
      |> (fun acc -> if !client_open then Unix.stdin :: acc else acc)
      |> (fun acc -> if !server_open then s2c :: acc else acc)
    in
    if fds = [] then finished := true
    else
      let ready, _, _ = Unix.select fds [] [] (-1.0) in
      List.iter
        (fun fd ->
          if fd = Unix.stdin && !client_open then
            (match read_chunk fd with
             | None | Some "" ->
                 client_open := false;
                 (try Unix.close c2s with _ -> ())
             | Some chunk ->
                 Buffer.add_string in_buf chunk;
                 (try process_buffered ()
                  with exn ->
                    log_stderr
                      ("proxy dropped frame: " ^ Printexc.to_string exn));
                 if !framing_dead then finished := true)
          else if fd = s2c && !server_open then
            (match read_chunk fd with
             | None | Some "" ->
                 server_open := false;
                 finished := true
             | Some chunk ->
                 Buffer.add_string out_pending chunk;
                 if Buffer.length out_pending > 0 then (
                   let data = Buffer.contents out_pending in
                   Buffer.clear out_pending;
                   (try
                      write_all Unix.stdout (Bytes.of_string data) 0
                        (String.length data)
                    with _ -> finished := true))))
        ready;
      if not !client_open && Buffer.length out_pending = 0 then
        (* client gone; give the server a moment via its own EOF *)
        if not !server_open then finished := true
  done;
  (try Unix.close c2s with _ -> ());
  (try Unix.close s2c with _ -> ())

let run_server () =
  Printexc.record_backtrace true;
  Cabol_lsp.Lsp_logger.log "CABOL LSP Main starting";
  let server = new Cabol_lsp.Cabol_lsp_server.cabol_lsp_server in
  let module J = Linol_lwt.Jsonrpc2 in
  let env = () in
  let jsonrpc_server = J.create_stdio ~env (server :> J.server) in
  let shutdown () = server#get_status = `ReceivedExit in
  Cabol_lsp.Lsp_logger.log "Running server loop";
  let fatal = ref false in
  (try Linol_lwt.run (J.run ~shutdown jsonrpc_server)
   with exn ->
     fatal := true;
     Cabol_lsp.Lsp_logger.log
       (Printf.sprintf "Server loop ended: %s" (Printexc.to_string exn)));
  if !fatal then begin
    Cabol_lsp.Lsp_logger.log "LSP Main exiting with fatal error";
    1
  end else begin
    Cabol_lsp.Lsp_logger.log "LSP Main exiting normally";
    0
  end

let () =
  Cabol_lsp.Lsp_logger.init_log_file ();
  Printexc.record_backtrace true;
  let to_server_r, to_server_w = Unix.pipe () in
  let from_server_r, from_server_w = Unix.pipe () in
  (match Unix.fork () with
   | 0 ->
       (* Server child: pipes become stdin/stdout. *)
       Unix.close to_server_w;
       Unix.close from_server_r;
       Unix.dup2 to_server_r Unix.stdin;
       Unix.dup2 from_server_w Unix.stdout;
       Unix.close to_server_r;
       Unix.close from_server_w;
       (* keep stderr for logging *)
       exit (run_server ())
   | pid ->
       Unix.close to_server_r;
       Unix.close from_server_w;
       (try proxy_loop ~c2s:to_server_w ~s2c:from_server_r
        with exn ->
          log_stderr ("proxy ended: " ^ Printexc.to_string exn));
       (try
          let _pid, status = Unix.waitpid [] pid in
          exit (match status with Unix.WEXITED n -> n | _ -> 1)
        with exn ->
          (* R2: a waitpid failure must never masquerade as a clean
             exit 0 — the server child's fate is unknown. *)
          log_stderr
            (Printf.sprintf "waitpid failed: %s" (Printexc.to_string exn));
          exit 1))
