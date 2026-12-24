(* Wave 5B 2a/2c: live stdio LSP dispatch.
   - The six formerly-dead advertised methods (references, formatting,
     foldingRange, workspace/symbol, semanticTokens/full, rename) are
     routed by Linol as typed requests to on_request_unhandled; they
     must return structured results, never the superclass
     "TODO: handle this request" failure.
   - A malformed JSON frame is answered with a framed ParseError
     (-32700) by the sanitizing proxy in cabol_lsp_main, and the
     server keeps serving subsequent requests. *)

open OUnit2

let exe_path () =
  match Sys.getenv_opt "CABOL_LSP_EXE" with
  | Some p -> p
  | None -> assert_failure "CABOL_LSP_EXE not set by dune stanza"

type client = { ic : in_channel; oc : out_channel; ec : in_channel }

let spawn () =
  let cmd = Filename.quote_command (exe_path ()) [] ^ " 2>/dev/null" in
  let ic, oc, ec = Unix.open_process_full cmd (Unix.environment ()) in
  { ic; oc; ec }

let close_client c =
  let _ =
    try Unix.close_process_full (c.ic, c.oc, c.ec) with _ -> Unix.WEXITED 0
  in
  ()

let send_raw c body =
  output_string c.oc
    (Printf.sprintf "Content-Length: %d\r\n\r\n%s" (String.length body) body);
  flush c.oc

let send_json c json = send_raw c (Yojson.Safe.to_string json)

let read_message c : Yojson.Safe.t =
  let len = ref None in
  let rec headers () =
    match input_line c.ic with
    | line ->
        let line =
          if String.length line > 0 && line.[String.length line - 1] = '\r'
          then String.sub line 0 (String.length line - 1)
          else line
        in
        if line = "" then ()
        else begin
          (match String.split_on_char ':' line with
           | k :: v :: _ ->
               if String.lowercase_ascii (String.trim k) = "content-length"
               then len := Some (int_of_string (String.trim v))
           | _ -> ());
          headers ()
        end
  in
  (try headers ()
   with End_of_file -> assert_failure "lsp closed stream mid-headers");
  let n = Option.value !len ~default:0 in
  let buf = Bytes.create n in
  (try really_input c.ic buf 0 n
   with End_of_file -> assert_failure "lsp closed stream mid-message");
  Yojson.Safe.from_string (Bytes.to_string buf)

let jget name = function
  | `Assoc f -> List.assoc_opt name f
  | _ -> None

let jint name j = match jget name j with Some (`Int i) -> Some i | _ -> None

let request_until_id c id =
  let rec loop () =
    let m = read_message c in
    if jint "id" m = Some id then m else loop ()
  in
  loop ()

let initialize c =
  send_json c
    (`Assoc
       [
         ("jsonrpc", `String "2.0");
         ("id", `Int 1);
         ("method", `String "initialize");
         ( "params",
           `Assoc
             [
               ("processId", `Null);
               ("capabilities", `Assoc []);
               ("rootUri", `Null);
               ("workspaceFolders", `Null);
             ] );
       ]);
  let resp = request_until_id c 1 in
  assert_bool "initialize result present"
    (match jget "result" resp with Some (`Assoc _) -> true | _ -> false);
  send_json c
    (`Assoc
       [
         ("jsonrpc", `String "2.0");
         ("method", `String "initialized");
         ("params", `Assoc []);
       ])

let shutdown c =
  send_json c
    (`Assoc
       [
         ("jsonrpc", `String "2.0");
         ("id", `Int 99);
         ("method", `String "shutdown");
         ("params", `Null);
       ]);
  let _ = request_until_id c 99 in
  send_json c
    (`Assoc [ ("jsonrpc", `String "2.0"); ("method", `String "exit") ])

let has_error resp = match jget "error" resp with Some _ -> true | _ -> false

let has_result resp =
  match jget "result" resp with Some _ -> true | _ -> false

let tests =
  [
    ( "advertised dead methods dispatch typed results" >:: fun _ ->
      let c = spawn () in
      Fun.protect ~finally:(fun () -> close_client c) (fun () ->
          initialize c;
          let uri = "file:///tmp/w5b_probe.cabol" in
          send_json c
            (`Assoc
               [
                 ("jsonrpc", `String "2.0");
                 ("method", `String "textDocument/didOpen");
                 ( "params",
                   `Assoc
                     [
                       ( "textDocument",
                         `Assoc
                           [
                             ("uri", `String uri);
                             ("languageId", `String "cabol");
                             ("version", `Int 1);
                             ("text", `String "IDENTIFICATION DIVISION.\n");
                           ] );
                     ] );
               ]);
          (* references (dead method #1) *)
          send_json c
            (`Assoc
               [
                 ("jsonrpc", `String "2.0");
                 ("id", `Int 2);
                 ("method", `String "textDocument/references");
                 ( "params",
                   `Assoc
                     [
                       ("textDocument", `Assoc [ ("uri", `String uri) ]);
                       ("position", `Assoc [ ("line", `Int 0); ("character", `Int 2) ]);
                       ("context", `Assoc [ ("includeDeclaration", `Bool true) ]);
                     ] );
               ]);
          let resp = request_until_id c 2 in
          assert_bool "references has result" (has_result resp);
          assert_bool "references has no error" (not (has_error resp));
          (* formatting (dead method #2) *)
          send_json c
            (`Assoc
               [
                 ("jsonrpc", `String "2.0");
                 ("id", `Int 3);
                 ("method", `String "textDocument/formatting");
                 ( "params",
                   `Assoc
                     [
                       ("textDocument", `Assoc [ ("uri", `String uri) ]);
                       ( "options",
                         `Assoc
                           [ ("tabSize", `Int 4); ("insertSpaces", `Bool true) ] );
                     ] );
               ]);
          let resp = request_until_id c 3 in
          assert_bool "formatting has result" (has_result resp);
          assert_bool "formatting has no error" (not (has_error resp));
          (* workspace/symbol (dead method #3) *)
          send_json c
            (`Assoc
               [
                 ("jsonrpc", `String "2.0");
                 ("id", `Int 4);
                 ("method", `String "workspace/symbol");
                 ("params", `Assoc [ ("query", `String "x") ]);
               ]);
          let resp = request_until_id c 4 in
          assert_bool "workspace/symbol has result" (has_result resp);
          assert_bool "workspace/symbol has no error" (not (has_error resp));
          shutdown c) );
    ( "malformed JSON frame answered and server survives" >:: fun _ ->
      let c = spawn () in
      Fun.protect ~finally:(fun () -> close_client c) (fun () ->
          initialize c;
          send_raw c "xxxxx";
          let resp =
            (let rec loop () =
               let m = read_message c in
               match jget "error" m with
               | Some (`Assoc fields)
                 when List.assoc_opt "code" fields = Some (`Int (-32700)) ->
                   m
               | _ -> loop ()
             in
             loop ())
          in
          let code =
            match jget "error" resp with
            | Some (`Assoc fields) -> (
                match List.assoc_opt "code" fields with
                | Some (`Int i) -> Some i
                | _ -> None)
            | _ -> None
          in
          assert_equal ~msg:"parse error code" (Some (-32700)) code;
          (* server still serves *)
          send_json c
            (`Assoc
               [
                 ("jsonrpc", `String "2.0");
                 ("id", `Int 10);
                 ("method", `String "workspace/symbol");
                 ("params", `Assoc [ ("query", `String "x") ]);
               ]);
          let resp = request_until_id c 10 in
          assert_bool "post-garbage result" (has_result resp);
          shutdown c) );
  ]

let () = run_test_tt_main ("lsp-stdio" >::: tests)
