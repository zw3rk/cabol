(* Handshake runner for the private single-route self-test.

   Links [cabol.karda] with [-linkall] so the private module initializer runs.
   Never references private modules by name; only checks the env handshake. *)

let env_key = "CABOL_KARDA_INTERNAL_SINGLE_ROUTE_TEST_STATE"

let () =
  match Sys.getenv_opt env_key with
  | Some "passed" ->
      print_endline "single-route internal handshake passed";
      exit 0
  | Some other ->
      Printf.eprintf
        "single-route handshake expected passed, got %S\n" other;
      exit 1
  | None ->
      prerr_endline "single-route handshake missing env state";
      exit 1
