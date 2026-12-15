(** Standard stdio Debug Adapter Protocol server for [cabol-dap].

    Speaks [Content-Length] framed JSON-RPC over the given channels:
    [initialize], [launch], [setBreakpoints], [configurationDone],
    [threads], [stackTrace], [scopes], [variables], [evaluate],
    [next], [stepIn], [stepOut], [continue] and [disconnect], emitting
    [initialized], [stopped], [output], [exited] and [terminated]
    events. One debug session per process. *)

val run : stdin:in_channel -> stdout:out_channel -> unit
(** Serve until [disconnect] or EOF on [stdin]. *)
