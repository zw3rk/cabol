(** Public FC05 CONTRACT command implementation used by [adabasic_main]. *)

type operation = Compile | Check | Eval | Format | Explain

val run : ?operation:operation -> string list -> int
