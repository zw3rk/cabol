(** PasCard facade — host IR, lower, parse, and smoke vertical path. *)

module Ast = Ast
module Assign = Assign
module Lower = Lower
module Parse = Parse
module Pretty = Pretty
module Host_eval = Host_eval
module Host_codec = Host_codec
module Bound_coll = Bound_coll
module Residual_sc = Residual_sc
module Datum_bound = Datum_bound
module Script_record = Script_record
module Canonical_v2 = Canonical_v2
module Route_capability = Route_capability
include Smoke

let compile_source_v1 ?config ?purpose src =
  Smoke.compile_source_v1 ?config ?purpose src
