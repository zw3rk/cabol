(** Public Karda facade — smoke entry points and documented modules.

    Internal builders ([Array_core], FC live/residual owners, …) remain in the
    library for tests but are not re-exported here; see [karda.mli]. *)

module Migration = Migration
module Surface = Surface
module Syntax = Syntax
module Typed = Typed
module Compatibility = Compatibility
module Karda_tooling = Karda_tooling
include Smoke
