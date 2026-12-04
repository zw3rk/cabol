(** Installed frontend bundle checks use the same descriptor/profile/runtime
    boundary as CABOL. Source admission stays in the owning frontend. *)
val selected : string list -> bool
val run : string list -> int option
