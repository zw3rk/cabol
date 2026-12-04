(** Shared test helper. Locates the project root by walking up from
    the test executable's directory looking for [dune-project], and
    chdirs into it once at module-load time so subsequent path
    references like [examples/aiken/fortuna.cabol] resolve.

    Tests reference [Lsp_test_helper.ready] to force a link
    dependency — the side effect happens before any test runs. *)

let project_root =
  let rec find_root dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then
        failwith "lsp_test_helper: no dune-project found above test binary"
      else find_root parent
  in
  find_root (Filename.dirname Sys.executable_name)

let () = Sys.chdir project_root

let ready = true
