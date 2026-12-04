(** Private, non-installed serializer of a real accepted A/B pair. *)
type t

val encode : Yojson.Safe.t -> string
val file_descriptor : string -> bytes -> Yojson.Safe.t

val capture :
  census:L4_public_route_runner.t ->
  route:L4_public_route_runner.Route.t ->
  reproducible:Cabol_family_evidence.Reproducibility_r5.Reproducible.t ->
  publication_a:Cabol_family_driver.Driver_d3.Publication.t ->
  publication_b:Cabol_family_driver.Driver_d3.Publication.t ->
  (t, string) result

val row : t -> Yojson.Safe.t
val provenance : t -> Yojson.Safe.t
val payloads : t -> (string * bytes) list
