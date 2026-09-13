(* M51 (controller-full-code-review-2026-09-12): test-support surface for the
   Midnight fake official-tool machinery.

   This module lives in a workspace-private, unwrapped library
   ([midnight_test_support], no [public_name]) on purpose:

   - the installed [cabol.midnight] interface must not advertise the fake-tool
     lifecycle constructors (see [Backend.make_official_*_config] consumers);
   - production code must never depend on this library (dune dependency
     direction: only test stanzas link it).

   The lifecycle *types* remain in [Backend] because the production official
   tool config records ([official_proof_tool_config.fake_lifecycle],
   [official_serializer_tool_config.serializer_fake_lifecycle]) embed them and
   the compile path's fake lifecycle JSON is pinned by test_midnight. Only the
   construction surface moved here, verbatim from [backend.ml]. *)

let make_official_fake_tool_lifecycle ?(version_exit_code = 0)
    ?(version_stdout = "fake-midnight-proof-tool 1.0")
    ?compatible_version_prefix ?(invocation_exit_code = 0) ?(outputs = []) () =
  {
    Cabol_midnight.Backend.version_exit_code = version_exit_code;
    Cabol_midnight.Backend.version_stdout = version_stdout;
    Cabol_midnight.Backend.compatible_version_prefix =
      compatible_version_prefix;
    Cabol_midnight.Backend.invocation_exit_code = invocation_exit_code;
    Cabol_midnight.Backend.outputs = outputs;
  }

let make_official_fake_serializer_lifecycle
    ?(version_exit_code = 0)
    ?(version_stdout = "fake-midnight-zkir-serializer 1.0")
    ?compatible_version_prefix ?(invocation_exit_code = 0)
    ?(validation_exit_code = 0) ?(outputs = []) () =
  {
    Cabol_midnight.Backend.serializer_version_exit_code = version_exit_code;
    Cabol_midnight.Backend.serializer_version_stdout = version_stdout;
    Cabol_midnight.Backend.serializer_compatible_version_prefix =
      compatible_version_prefix;
    Cabol_midnight.Backend.serializer_invocation_exit_code =
      invocation_exit_code;
    Cabol_midnight.Backend.serializer_validation_exit_code =
      validation_exit_code;
    Cabol_midnight.Backend.serializer_outputs = outputs;
  }
