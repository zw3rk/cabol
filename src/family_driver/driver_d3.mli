type durability = Durable | Parent_sync_uncertain

type error

module Publication : sig
  type t
  val directory : t -> string
  val receipt_path : t -> string
  val receipt_bytes : t -> bytes
  val receipt_sha256 : t -> Cabol_family_evidence.Sha256_hex.t
  val content_sha256 : t -> Cabol_family_evidence.Sha256_hex.t
  val durability : t -> durability
end

(** Consume the accepted D2 run, verify its positive and invalid source and
    artifact facts against the sealed D3 input, then publish one immutable
    bundle. The destination parent must be its canonical absolute path and an
    owner-held 0700 directory. [destination_leaf] is one path component.
    Publication never overwrites an entry. All files are exclusive 0600
    writes, [receipt.json] is created last, and a no-replace rename makes the
    complete 0700 bundle visible. A parent-directory fsync failure after that
    rename returns [Parent_sync_uncertain], not a false failure. The checks
    detect sequential and accidental races; they do not claim exclusion of a
    continuously hostile same-UID process. The receipt copies the sealed R2
    invalid diagnostic. D3 does not parse command output or claim that the D2
    invalid route emitted that diagnostic. *)
val publish :
  destination_parent:string ->
  destination_leaf:string ->
  evidence:Cabol_family_evidence.Publication_input_d3.Accepted.t ->
  run:Driver_d2.Run.t ->
  (Publication.t, error) result

(** Revalidate the exact canonical receipt and every no-link file against the
    sealed D3 input. Validation has a 16 MiB per-file and 64 MiB combined cap.
    It rejects missing, extra, linked, special, owner/mode-changed, or
    digest-changed entries. The checks detect sequential and accidental races;
    they do not claim exclusion of a continuously hostile same-UID process. *)
val validate_against :
  evidence:Cabol_family_evidence.Publication_input_d3.Accepted.t ->
  directory:string ->
  (Publication.t, error) result

val error_code : error -> string
val error_location : error -> string
val error_message : error -> string
