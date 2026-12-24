(** Standard stdio Debug Adapter Protocol server for [cabol-dap].

    Speaks [Content-Length] framed JSON-RPC over the given channels:
    [initialize], [launch], [setBreakpoints], [configurationDone],
    [threads], [stackTrace], [scopes], [variables], [evaluate],
    [next], [stepIn], [stepOut], [continue] and [disconnect], emitting
    [initialized], [stopped], [output], [exited] and [terminated]
    events. One debug session per process. *)

val run : stdin:in_channel -> stdout:out_channel -> unit
(** Serve until [disconnect] or EOF on [stdin]. Malformed framing is
    answered with a structured DAP error response and terminates the
    loop cleanly; a handler exception becomes an error response for
    that request without killing the server. *)

type read_result =
  | Message of Yojson.Safe.t
  | Clean_eof
  | Framing_error of string

val read_message_result : in_channel -> read_result
(** Read one [Content-Length]-framed message. [Clean_eof] only at a
    message boundary; bad/negative/oversized lengths, truncated
    headers or bodies and invalid JSON are [Framing_error], never
    raised exceptions. *)
