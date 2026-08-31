(** Emit backend failures through the approved family machine-diagnostic
    protocol.

    This module is the shared CLI edge for the four language frontends. It
    does not invent a diagnostic when the backend supplied no
    protocol-valid located error. *)

(** [stderr_line diagnostics] returns the protocol line for the first
    error-severity diagnostic that has a valid protocol code and primary
    source location.

    The returned string includes the protocol-required trailing newline.
    Warnings, unlocated errors, and errors that cannot be represented by the
    protocol are skipped. *)
val stderr_line : Diagnostic.t list -> string option

(** [emit_failure ~empty_stdout diagnostics] writes the line selected by
    [stderr_line] to standard error and returns [true]. It returns [false]
    without writing when no error can be represented by the protocol.

    When [empty_stdout] is [true], the function flushes standard output before
    emitting the error. Callers must invoke it before writing success output;
    it cannot retract bytes that a caller already wrote. *)
val emit_failure : empty_stdout:bool -> Diagnostic.t list -> bool
