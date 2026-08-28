(** THE shared pluc subprocess + cost-parsing harness (DEBT-SURF2, one copy).

    The process-managing pluc callers route through this module:
    [Basic_pluc_measurement] (AdaBasic), [Flagship_process] /
    [Measurement_tools] (PasCard), and both [Flagship_envelope] cores
    (DEBT-SURF1, same seam). A pre-existing family of simple [Sys.command]
    shelling sites does NOT (see the DEBT-SURF2 remainder note in
    lode/DEBT.md). The knobs the callers historically disagreed on
    are parameters here: timeout budget + normalizer policy (0.01s floor /
    3600s ceiling — the adv0821 clamp-wave semantics), the outer
    [timeout -k 2s 20s pluc --timeout 15] argv spelling, byte caps, and the
    terminate/reap grace. Frontend result types and error vocabularies stay
    in the frontends; adapters delegate.

    The cost-line grammar is deliberately the strict one pinned by the
    AdaBasic suite: a complete [({cpu: N | mem: N})] line with positive
    [N] (zero, junk, overflow, prefix, and suffix forms are rejected). pluc
    emits exactly one such line, so the canonical last-match scan order is
    observationally identical to every former per-FE scan order. *)

(** {b Cost lines} — one pure implementation. *)
type cost = { cpu : int; mem : int }

(** Parse one complete [({cpu: N | mem: N})] line with positive [N]. *)
val parse_cost_line : string -> cost option

(** Last parseable cost line of a captured output (canonical scan order). *)
val cost_line_of_output : string -> cost option

(** {b Timeout policy} — adv0821 clamp-wave semantics: enforce only a
    0.01s floor (zero/negative/NaN) and a 3600s finite ceiling for
    non-finite or absurd budgets; every configured budget in between is
    respected as given. *)
val min_timeout_seconds : float
val max_timeout_seconds : float
val normalize_timeout_seconds : float -> float

(** {b Outer-timeout argv spelling} (as policy data): the subprocess is
    wrapped in [timeout -k <kill> <wall> <command> --timeout <inner>]. *)
type timeout_policy = { wall : string; kill : string; inner : string }

val default_timeout_policy : timeout_policy

(** Full argv (["timeout"; "-k"; kill; wall; command; "--timeout"; inner; …])
    for the given trailing [arguments]. *)
val timeout_wrapper_argv :
  ?policy:timeout_policy -> ?command:string -> string list -> string list

(** Spawn that argv with the [timeout]→[gtimeout] fallback. *)
val create_timeout_process :
  argv:string array ->
  Unix.file_descr -> Unix.file_descr -> Unix.file_descr -> int

(** {b Waitpid machinery} — EINTR-safe; the terminal variant reaps stopped
    children via SIGKILL (see [Basic_pluc_measurement] for the rationale). *)
val waitpid_nointr : int -> int * Unix.process_status
val waitpid_terminal_nointr : int -> int * Unix.process_status

type wait_outcome =
  | Still_running
  | Reaped of Unix.process_status
  | Wait_failed of string

(** One EINTR-safe [WNOHANG] poll; [ECHILD] reads as a clean exit-0 reap. *)
val wait_once : int -> wait_outcome

(** EINTR-safe [Unix.select] sleep used by the poll loops. *)
val sleep_retry : float -> unit

(** Blocking EINTR-safe wait; [None] when the child is not waitable. *)
val wait_blocking : int -> Unix.process_status option

(** SIGTERM, poll for [~grace] seconds, then SIGKILL + blocking reap. *)
val terminate_and_reap : grace:float -> int -> Unix.process_status option

(** {b Poll loop} — deadline-driven [WNOHANG] loop with an optional output
    policer consulted before each wait and once more after a reap. *)
type poll_outcome =
  | Poll_reaped of Unix.process_status
  | Poll_timed_out of Unix.process_status option
      (** [None] when the timed-out child could not be reaped. *)
  | Poll_output_limit of string
  | Poll_wait_failed of string

val poll :
  grace:float -> policer:(unit -> string option) -> pid:int -> deadline:float -> poll_outcome

(** {b Process spawn} — [~stdin] defaults to inheriting the parent's. *)
val create_process :
  command:string ->
  argv:string array ->
  ?stdin:Unix.file_descr ->
  stdout:Unix.file_descr ->
  stderr:Unix.file_descr ->
  unit ->
  int

(** {b Output policing} — [Some reason] when [path] exceeds [cap] or its
    size cannot be read (PasCard's live cap semantics). *)
val file_size_over : cap:int -> string -> string option

(** {b Temp files + bounded IO}. *)
val remove_file : string -> unit
val write_string : string -> string -> unit

(* Channel-based capped reads (AdaBasic's semantics: exact-length read of a
   finished temp file; [~operation] labels the cap error). *)
val read_bytes_capped : operation:string -> cap:int -> string -> (bytes, string) result
val read_string_capped : operation:string -> cap:int -> string -> (string, string) result

(* Fd-based streaming bounded read (PasCard's semantics and error strings:
   "<stream> output limit exceeded" / "<stream> output read failed: …"). *)
val read_bounded : stream:string -> cap:int -> string -> (bytes, string) result

(* Result-typed IO with the exception-catching semantics Karda's envelope
   used for its temp-file pairs. *)
val try_write_text : string -> string -> (unit, string) result
val try_read_bytes : string -> (bytes, string) result

(** Allocate a temp input/output pair; every unlink is attempted and cleanup
    failures surface as [Error] (Karda's semantics — the callback itself
    returns a result and exceptions it raises are caught into [Error]). *)
val with_temp_files :
  prefix:string -> (string -> string -> ('a, string) result) -> ('a, string) result

(** {b Byte caps} the harness was unified on: 2 MiB input / 4 MiB output. *)
val max_input_bytes : int
val max_output_bytes : int

(** {b pluc argv construction} — flag spellings shared by the envelope
    cores; prepend the caller's pluc command/path. *)
val argv_echo_flat : input:string -> string list
val argv_costs_stdout : arg:string -> input:string -> string list
val argv_parse_only_flat : input:string -> string list

(** {b Size metrics} — the text/compact/flat/double-CBOR core both flagship
    envelopes implement. *)
type size = Available of int | Unavailable of string

val optional_text_size : missing:string -> string option -> size

(** CIP-57 double-CBOR wrap of flat bytes, as a byte length. *)
val double_cbor_byte_size : bytes -> (int, string) result

(** Flat + double-CBOR sizes from a flat-encoding result: both sizes track
    the flat outcome's availability. *)
val flat_and_double_cbor : (bytes, string) result -> size * size

(** pluc's Data-constant spelling: the canonical CABOL rendering with the
    Data constructor names normalized to pluc's initial capitals. *)
val data_constant : Cabol_uplc.Uplc_ast.data -> string

(** Shared needle/replacement text helper. *)
val replace_all : needle:string -> replacement:string -> string -> string

(** {b Contained argv execution}.  The program is resolved from the supplied
    environment and cwd before the shell-free spawn.  Stdout and stderr are
    captured separately under one combined byte limit.  This trusted-tool
    seam does not make executable-path identity atomic against concurrent
    same-uid replacement.  A payload that creates a new session can escape
    the normal process-group cleanup and is outside this containment claim. *)
type stdin_policy = Inherit_stdin | Dev_null_stdin
type contained_status = Exited of int | Signaled of int
type contained_result = {
  status : contained_status;
  stdout : bytes;
  stderr : bytes;
}

type contained_failure_kind =
  | Invalid_request
  | Program_missing
  | Program_not_executable
  | Program_format
  | Spawn_failed
  | Timed_out
  | Output_limit
  | Supervision_failed
  | Cleanup_failed

type contained_failure

val contained_failure_kind : contained_failure -> contained_failure_kind
val contained_failure_message : contained_failure -> string
val contained_failure_stdout : contained_failure -> bytes
val contained_failure_stderr : contained_failure -> bytes

val run_contained :
  program:string -> argv:string array -> environment:string array ->
  cwd:string -> stdin:stdin_policy -> wall_seconds:float ->
  term_grace_seconds:float -> kill_grace_seconds:float ->
  output_bytes:int -> (contained_result, contained_failure) result
