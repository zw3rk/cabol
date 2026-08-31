(** Transactional five-file publication for the installed public compile profile.

    Temp names use [.karda-public-] so residue checks stay language-owned. The
    production entry always uses [Unix.rename]. {!For_test} exposes a rename
    override for retained rollback-stage coverage; the installed [karda]
    executable never calls it. *)

val publish : (string * string) list -> (unit, string) result

(** Test-only rename override. All other operations use the real filesystem,
    and the override is scoped to this call. *)
module For_test : sig
  val publish :
    rename:(string -> string -> unit) ->
    (string * string) list ->
    (unit, string) result
end
