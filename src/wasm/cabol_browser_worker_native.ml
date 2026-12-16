(** Native harness for the browser-engine dispatch core.

    Reads one JSON request per line from stdin, writes one JSON
    response per line to stdout. Identical semantics to the browser
    bundle ([Cabol_browser_core.dispatch]); used by the OUnit2 suite
    in [test/wasm] and handy for shell-level smoke checks:

    [echo '{"method":"ping"}' | cabol_browser_worker_native] *)

let () =
  let rec loop () =
    match input_line stdin with
    | line ->
        if String.trim line <> "" then
          print_endline (Cabol_browser_core.dispatch line)
        else print_newline ();
        flush stdout;
        loop ()
    | exception End_of_file -> ()
  in
  loop ()
