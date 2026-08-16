(** Karda facade — smoke vertical path + Array_core host algebra + surface.

    [Array_core] is the M3 bulk-algebra module (map/filter/group/reduce +
    conservation/obligation proofs); [Surface] is the public array-language
    source route. Both compile decisions through the shared CPS path.

    R5: the retired tabular dialect's host IR is no longer part of this
    package. [Migration] owns the [KARD-E1008] boundary. *)

module Migration = Migration
module Array_core = Array_core
module Array_ir = Array_ir
module Fc01 = Fc01
module Fc01_live = Fc01_live
module Fc01_residual = Fc01_residual
module Fc03_residual = Fc03_residual
module Fc03_live = Fc03_live
module Fc05 = Fc05
module Fc05_live = Fc05_live
module Fc05_residual = Fc05_residual
module Flagship_envelope = Flagship_envelope
module Audit_plan = Audit_plan
module Karda_tooling = Karda_tooling
module Residual_sc = Residual_sc
module Surface = Surface
module Syntax = Syntax
module Typed = Typed
module Output_mask = Output_mask
module Output_mask_residual = Output_mask_residual
module Reference = Reference
module Compatibility = Compatibility
include Smoke
