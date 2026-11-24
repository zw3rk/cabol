(** ADDENDUM 13(5) (user decision 2026-11-23, lane 86 r27): compiler
    debug environment variables.

    Test and development builds (`dune build`, `dune test`: the dev
    profile) honour every compiler debug variable. Release builds
    (`--profile release`: the nix flake release build) ignore all of
    them: {!getenv_opt} returns [None] without reading the environment.

    Only compiler debug/dump/trace variables route through here (every
    [CABOL_DEBUG_*], [LANE90_DUMP_ELIDABLE], [CABOL_TOTALITY_TRACE*],
    [CABOL_PHASE_TIMINGS], [CABOL_BETA2_KEEPER_LOG], the CardaLog
    [CABOL_CARDALOG_TEST_FAIL_*] / [CABOL_CARDALOG_PUBLIC_PROFILE_TESTING]
    test hooks). Toolchain configuration (Midnight pins and profiles,
    [KARDA_TOOLING_SERIALIZER*], the LSP log knob) and process
    infrastructure ([PATH], [PWD], [HOME]) are not compiler debug
    variables and keep reading [Sys.getenv_opt] directly. *)

(** True only in release-profile builds. Baked at build time. *)
val release_build : bool

(** [getenv_opt name] reads the variable in dev/test builds and returns
    [None] in release builds. Call only for the debug variables above. *)
val getenv_opt : string -> string option
