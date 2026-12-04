(** WO-named installed public compile-profile executable.

    Thin wrapper over {!Public_compile_profile_suite.suite} — same suite as
    [test_public_compile_profile]. *)

open OUnit2

let () = run_test_tt_main Public_compile_profile_suite.suite
