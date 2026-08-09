(** Transactional installation of the files emitted by [compile-contract]. *)

type pending_file = { path : string; contents : bytes }

val install : pending_file list -> (unit, string) result

(** Test-only operation override.  All operations other than [rename] use the
    real filesystem, and the override is scoped to this call. *)
module For_test : sig
  val install :
    rename:(string -> string -> unit) -> pending_file list -> (unit, string) result
end
