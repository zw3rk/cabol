(** Test-only retired host-IR facade (lane 88 r26).

    Re-exports the retired host-IR surface that left the installed
    [cabol.pascard] library (ADDENDUM 12(3)(7) dedicated deletion lane):
    host AST, lowering, pretty-printing, host eval/codec, bounded
    collections, script records, and the retired compile entries
    ([Host_ir_compile]). In-tree tests link this module; nothing
    installed depends on it. *)

module Ast = Ast
module Assign = Assign
module Lower = Lower
module Pretty = Pretty
module Host_eval = Host_eval
module Host_codec = Host_codec
module Bound_coll = Bound_coll
module Script_record = Script_record

include Host_ir_compile
