(** Compatibility alias: the source-map v3 {e decoder} now lives in
    [Source_map_v3_reader] (the generator is [Cabol_uplc.Source_map_v3_writer]
    — the two used to share the name [Source_map_v3] in different
    libraries, which is exactly what open modules could not tell apart).

    Kept so the four FE packages and their tests, which are owned by
    other lanes, keep compiling against [Cabol_backend.Source_map_v3.*].
    New code must use [Cabol_backend.Source_map_v3_reader] directly; FE
    migration is tracked in DEBT.md. *)
include Source_map_v3_reader
