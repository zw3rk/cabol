(** Release-profile gate for compiler debug/test environment knobs.

    Every [CABOL_DEBUG_*] knob — plus the handful of behaviour- or
    diagnostic-altering compiler knobs that do not carry the [CABOL_DEBUG_]
    prefix — is honoured in [dev]/[test] builds and completely ignored in
    [--profile release] builds. A release compiler is therefore a pure
    function of its inputs (sources, flags, and runtime/tool-path
    environment); setting a debug knob cannot change release artifacts or
    diagnostics.

    Runtime and tool-path environment ([CABOL_MIDNIGHT_*], [KARDA_TOOLING_*],
    [CABOL_MIDNIGHT_PHASE_TIMINGS], [PATH]/[HOME]/..., ...) always passes
    through untouched in every profile. *)

(** True exactly when this binary was built with [--profile release]. *)
val is_release : bool

(** True when [name] is a compiler debug/behaviour knob that release builds
    must ignore. Covers every [CABOL_DEBUG_*] name (prefix match) plus the
    non-prefixed compiler knobs: [CABOL_TOTALITY_TRACE],
    [CABOL_TOTALITY_TRACE_TERMS], [CABOL_BETA2_KEEPER_LOG],
    [CABOL_CARDALOG_PUBLIC_PROFILE_TESTING],
    [CABOL_CARDALOG_TEST_FAIL_MANIFEST],
    [CABOL_CARDALOG_TEST_FAIL_RENAME_AT],
    [CABOL_CARDALOG_TEST_FAIL_VALIDATION], [CABOL_PHASE_TIMINGS], and
    [LANE90_DUMP_ELIDABLE]. *)
val is_gated : string -> bool

(** [get_opt name] reads the environment like [Sys.getenv_opt], except a
    gated name yields [None] in release builds no matter what the process
    environment holds. Ungated names always read the live environment. *)
val get_opt : string -> string option

(** [is_set name] is [get_opt name <> None]. *)
val is_set : string -> bool

(** [is_enabled name] is [get_opt name = Some "1"]. *)
val is_enabled : string -> bool

(** Release-profile flag under txid-width's name ([release_build]
    is [is_release]). Baked at build time. *)
val release_build : bool

(** [getenv_opt name] reads the environment in dev/test builds and
    returns [None] in release builds, for EVERY name (unlike [get_opt],
    no fine-grained gate: toolchain/process names are also ignored in
    release). Preserves txid-width's 58 call sites verbatim. *)
val getenv_opt : string -> string option
