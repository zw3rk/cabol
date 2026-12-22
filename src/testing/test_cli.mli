(** Shared [<lang> test FILE] plumbing for all thirteen binaries:
    uniform argument parsing (flags before or after [FILE]),
    test-block extraction/stripping, one compile through the real
    frontend pipeline, and the shared [Test_runner].

    Exit codes: [0] all tests pass, [1] a test/property fails (or
    the contract does not compile), [2] usage / test-block parse
    errors. *)

open Cabol_backend
open Test_spec

type options = {
  file : string;
  cases : int;
  seed : int64;
  max_shrinks : int;
  level : Cabol_common.Optimization_level.t option;
  pluc : bool;
  check_cli : Cabol_common.Check_policy.cli;
}

val default_seed : int64

(** Parse [test] arguments. [Error status] has already printed the
    usage error; [status] is [2]. *)
val parse_args : tool:string -> string list -> (options, int) result

val usage_line : string -> string
(** [<tool> test FILE [--cases N] [--seed N] [--max-shrinks N] ...] *)

(** Read [path], extract inline tests, compile the *stripped*
    source through [compile], and run the tests. [compile] receives
    the requested optimization level, the check-policy CLI value
    and the stripped source; it prints diagnostics itself and
    returns [None] on compile failure. *)
val run_with_compile :
  tool:string ->
  lang ->
  options ->
  compile:
    (Cabol_common.Optimization_level.t option ->
     Cabol_common.Check_policy.cli ->
     string ->
     Backend_artifacts.t option) ->
  int

(** Strip inline test blocks from [source] for [compile]-family
    commands. Returns the source unchanged when it has no blocks;
    [Error] on a malformed block. *)
val strip_source : lang -> string -> (string, string) result

(** Call [f] with a path to a copy of [path] stripped of inline
    test blocks (written beside the original so relative COPY /
    include resolution is unchanged, removed afterwards). When
    the file has no test blocks, [f] receives [path] itself.
    [Error] when the test blocks are malformed. File-read errors
    are passed through to [f] untouched. *)
val with_stripped_file : lang -> path:string -> f:(string -> 'a) -> ('a, string) result
