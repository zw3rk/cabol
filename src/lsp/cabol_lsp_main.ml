(* Main entry point for CABOL LSP server *)

open Lwt.Syntax

(* Create a simple logs reporter *)
let create_reporter () =
  let report _src level ~over k msgf =
    let k _ = over (); k () in
    msgf @@ fun ?header ?tags:_ fmt ->
    let ppf = if level = Logs.Error then stderr else stdout in
    Fmt.kpf k ppf ("[%a] @[" ^^ fmt ^^ "@]@.")
      Logs.pp_level level
  in
  { Logs.report }

let () =
  (* Set up logging *)
  Logs.set_reporter (create_reporter ());
  Logs.set_level (Some Logs.Info);
  
  (* Run the LSP server *)
  let server = new Cabol_lsp_server.cabol_lsp_server in
  let task = 
    let* () = Linol_lwt.Stdio.start server in
    Lwt.return_unit
  in
  
  (* Start the server *)
  match Lwt_main.run task with
  | () -> exit 0
  | exception e ->
      let msg = Printexc.to_string e in
      Printf.eprintf "LSP server error: %s\n" msg;
      exit 1