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

let request_until_str_id c id =
  let rec loop () =
    let m = read_message c in
    if jget "id" m = Some (`String id) then m else loop ()
  in
  loop ()

let error_code resp =
  match jget "error" resp with
  | Some (`Assoc fields) -> (
      match List.assoc_opt "code" fields with Some (`Int i) -> Some i | _ -> None)
  | _ -> None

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
    ( "string ids echo; -32601/-32602 split (R2)" >:: fun _ ->
      let c = spawn () in
      Fun.protect ~finally:(fun () -> close_client c) (fun () ->
          (* initialize with a STRING id: response must echo the
             exact string, not a coerced integer. *)
          send_json c
            (`Assoc
               [
                 ("jsonrpc", `String "2.0");
                 ("id", `String "init-str");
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
          let resp = request_until_str_id c "init-str" in
          assert_bool "string-id initialize result"
            (has_result resp && not (has_error resp));
          send_json c
            (`Assoc
               [
                 ("jsonrpc", `String "2.0");
                 ("method", `String "initialized");
                 ("params", `Assoc []);
               ]);
          (* Unknown method: -32601 Method not found, string id echo. *)
          send_json c
            (`Assoc
               [
                 ("jsonrpc", `String "2.0");
                 ("id", `String "bogus-7");
                 ("method", `String "textDocument/bogusMethod");
                 ("params", `Assoc []);
               ]);
          let resp = request_until_str_id c "bogus-7" in
          assert_equal ~msg:"unknown method is -32601" (Some (-32601))
            (error_code resp);
          (* Known method, undecodable params: -32602 Invalid params
             (R2: NOT -32600, which is for a malformed envelope). *)
          send_json c
            (`Assoc
               [
                 ("jsonrpc", `String "2.0");
                 ("id", `String "badparams");
                 ("method", `String "textDocument/hover");
                 ( "params",
                   `Assoc
                     [ ("textDocument", `Assoc [ ("uri", `Int 123) ]) ] );
               ]);
          let resp = request_until_str_id c "badparams" in
          assert_equal ~msg:"bad params is -32602" (Some (-32602))
            (error_code resp);
          (* Standard LSP method this server does not implement:
             -32601 Method not found (R2: NOT -32603 InternalError). *)
          send_json c
            (`Assoc
               [
                 ("jsonrpc", `String "2.0");
                 ("id", `Int 43);
                 ("method", `String "textDocument/prepareRename");
                 ( "params",
                   `Assoc
                     [
                       ( "textDocument",
                         `Assoc [ ("uri", `String "file:///tmp/w5b_probe.cabol") ] );
                       ( "position",
                         `Assoc [ ("line", `Int 0); ("character", `Int 0) ] );
                     ] );
               ]);
          let resp = request_until_id c 43 in
          assert_equal ~msg:"unsupported standard method is -32601"
            (Some (-32601)) (error_code resp);
          (* Integer ids still work after the string-id traffic. *)
          send_json c
            (`Assoc
               [
                 ("jsonrpc", `String "2.0");
                 ("id", `Int 42);
                 ("method", `String "workspace/symbol");
                 ("params", `Assoc [ ("query", `String "x") ]);
               ]);
          let resp = request_until_id c 42 in
          assert_bool "int id still served" (has_result resp);
          shutdown c) );
    ( "completion prefix honors utf16 columns" >:: fun _ ->
      let c = spawn () in
      Fun.protect ~finally:(fun () -> close_client c) (fun () ->
          initialize c;
          let uri = "file:///tmp/utf16_completion.cabol" in
          let lines =
            [
              "IDENTIFICATION DIVISION.";
              "CONTRACT-ID. UTF16COMP.";
              "";
              "ENVIRONMENT DIVISION.";
              "CONFIGURATION SECTION.";
              "       COMPILER-TARGET. CARDANO-UPLC-V3.";
              "";
              "DATA DIVISION.";
              "WORKING-STORAGE SECTION.";
              "01 WS-ITEM PIC X(10).";
              "";
              "PROCEDURE DIVISION.";
              "MAIN-PARA.";
              "*> 😀 PERFORM";
              "    ACCEPT.";
              "";
              "END CONTRACT UTF16COMP.";
            ]
          in
          let text = String.concat "\n" lines ^ "\n" in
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
                             ("text", `String text);
                           ] );
                     ] );
               ]);
          (* The [*-> 😀 PERFORM] line is index 13; its utf16 length
             is 13 ("*> " + emoji(2) + " " + PERFORM). At that column
             the prefix ends with PERFORM, so paragraph completions
             (MAIN-PARA) must be offered — byte slicing would cut
             the prefix to [PERFOR] and miss the branch. *)
          send_json c
            (`Assoc
               [
                 ("jsonrpc", `String "2.0");
                 ("id", `String "comp-1");
                 ("method", `String "textDocument/completion");
                 ( "params",
                   `Assoc
                     [
                       ("textDocument", `Assoc [ ("uri", `String uri) ]);
                       ( "position",
                         `Assoc [ ("line", `Int 13); ("character", `Int 13) ] );
                     ] );
               ]);
          let resp = request_until_str_id c "comp-1" in
          assert_bool "completion has result" (has_result resp);
          let labels =
            match jget "result" resp with
            | Some (`Assoc fields) -> (
                match List.assoc_opt "items" fields with
                | Some (`List items) ->
                    List.filter_map
                      (fun it ->
                        match it with
                        | `Assoc f -> (
                            match List.assoc_opt "label" f with
                            | Some (`String s) -> Some s
                            | _ -> None)
                        | _ -> None)
                      items
                | _ -> [])
            | _ -> []
          in
          assert_bool "paragraph completion offered after PERFORM"
            (List.exists (fun l -> l = "MAIN-PARA") labels);
          shutdown c) );
    ( "stale didChange cannot diverge hover text (R2 dual-store)" >:: fun _ ->
      let c = spawn () in
      Fun.protect ~finally:(fun () -> close_client c) (fun () ->
          initialize c;
          let uri = "file:///tmp/r2dual.cabol" in
          let text_a =
            "IDENTIFICATION DIVISION.\nCONTRACT-ID. DUALPROBE.\n\nDATA \
             DIVISION.\nWORKING-STORAGE SECTION.\n01 WS-ALPHA PIC X(10).\n\nPROCEDURE \
             DIVISION.\nMAIN.\n    DISPLAY WS-ALPHA.\n    ACCEPT.\n\nEND CONTRACT \
             DUALPROBE.\n"
          in
          let text_b =
            "IDENTIFICATION DIVISION.\nCONTRACT-ID. DUALPROBE.\n\nDATA \
             DIVISION.\nWORKING-STORAGE SECTION.\n01 WS-BETA PIC X(10).\n\nPROCEDURE \
             DIVISION.\nMAIN.\n    DISPLAY WS-BETA.\n    ACCEPT.\n\nEND CONTRACT \
             DUALPROBE.\n"
          in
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
                             ("text", `String text_a);
                           ] );
                     ] );
               ]);
          let hover_value id =
            send_json c
              (`Assoc
                 [
                   ("jsonrpc", `String "2.0");
                   ("id", `Int id);
                   ("method", `String "textDocument/hover");
                   ( "params",
                     `Assoc
                       [
                         ( "textDocument", `Assoc [ ("uri", `String uri) ] );
                         ( "position",
                           `Assoc [ ("line", `Int 9); ("character", `Int 13) ] );
                       ] );
                 ]);
            let resp = request_until_id c id in
            match jget "result" resp with
            | Some (`Assoc fields) -> (
                match List.assoc_opt "contents" fields with
                | Some (`Assoc cf) -> (
                    match List.assoc_opt "value" cf with
                    | Some (`String s) -> s
                    | _ -> "")
                | _ -> "")
            | _ -> ""
          in
          let contains hay needle =
            let hl = String.length hay and nl = String.length needle in
            let rec go i =
              if i + nl > hl then false
              else if String.sub hay i nl = needle then true
              else go (i + 1)
            in
            go 0
          in
          let before = hover_value 2 in
          assert_bool "pre-change hover mentions WS-ALPHA"
            (contains before "WS-ALPHA");
          (* Equal version (1 <= stored 1): stale. CABOL's store
             rejects it; Linol's own store is mutated by its didChange
             handling BEFORE our callback — hover must still read
             the coherent CABOL text. *)
          send_json c
            (`Assoc
               [
                 ("jsonrpc", `String "2.0");
                 ("method", `String "textDocument/didChange");
                 ( "params",
                   `Assoc
                     [
                       ("textDocument", `Assoc [ ("uri", `String uri); ("version", `Int 1) ]);
                       ( "contentChanges",
                         `List [ `Assoc [ ("text", `String text_b) ] ] );
                     ] );
               ]);
          let after = hover_value 3 in
          assert_bool "hover after stale change still reads coherent WS-ALPHA text"
            (contains after "WS-ALPHA");
          assert_bool "hover after stale change does not read stale WS-BETA text"
            (not (contains after "WS-BETA"));
          shutdown c) );
  ]

let () = run_test_tt_main ("lsp-stdio" >::: tests)
