(** Installed frontend bundle checks use the same descriptor/profile/runtime
    boundary as CABOL. Source admission stays in the owning frontend. *)
val selected : string list -> bool
val run : string list -> int option

(** Prove an already-validated bundle descriptor through the local proof
    runner (the same bridge request as [<lang> check BUNDLE --prove]).
    Returns the runner result JSON and its exit code, or the bridge
    error. A missing runner/profile fails closed as ENVIRONMENT. *)
val prove_descriptor :
  descriptor:Yojson.Safe.t ->
  scenarios:string ->
  Midnight_product_cli.common ->
  (Yojson.Safe.t * int, Midnight_product_bridge.error) result
