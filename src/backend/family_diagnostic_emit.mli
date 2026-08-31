(** Emit backend failures through the approved family machine-diagnostic
    protocol.

    This module is the shared CLI edge for the four language frontends. It
    does not invent a diagnostic when the backend supplied no located error. *)

(** [stderr_line diagnostics] returns the protocol line for the first
    error-severity diagnostic that has a primary source location.

    The returned string includes the protocol-required trailing newline.
    Warnings and unlocated errors do not produce a line. *)
val stderr_line : Diagnostic.t list -> string option

(** [emit_failure ~empty_stdout diagnostics] writes the line selected by
    [stderr_line] to standard error and returns [true]. It returns [false]
    without writing when no located error is available.

    When [empty_stdout] is [true], the function flushes standard output before
    emitting the error. Callers must invoke it before writing success output;
    it cannot retract bytes that a caller already wrote. *)
val emit_failure : empty_stdout:bool -> Diagnostic.t list -> bool
