(** FC03's bounded fixture bridge.

    The emitted required_signer facts use the validated double-quoted
    lowercase-hex key spelling (FAM-2: 28-byte keys build; any other
    length refuses at check with CLOG-E2013).  The [pkh_<lowercase-even-hex>]
    codec stays the injective bridge-local encoding of raw nominal
    [Pub_key_hash] bytes for row evidence.  Neither spelling is an
    extension to general CardaLog syntax. *)

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type limits = {
  max_required_occurrences : Z.t;
  max_actual_occurrences : Z.t;
  max_present_occurrences : Z.t;
  max_threshold : Z.t;
  max_threshold_result : Z.t;
  max_byte_length : Z.t;
  max_code_size : Z.t;
}

val default_limits : limits

type fixture = {
  required : Cabol_kernel.Types.Pub_key_hash.t list;
  actual : Cabol_kernel.Types.Pub_key_hash.t list;
  threshold : Z.t;
  limits : limits;
}

type raw_fixture = fixture

val make_fixture :
  ?limits:limits ->
  required:Cabol_kernel.Types.Pub_key_hash.t list ->
  actual:Cabol_kernel.Types.Pub_key_hash.t list ->
  threshold:Z.t ->
  unit -> (fixture, error) result

val make :
  ?limits:limits ->
  required:Cabol_kernel.Types.Pub_key_hash.t list ->
  actual:Cabol_kernel.Types.Pub_key_hash.t list ->
  threshold:Z.t ->
  unit -> (fixture, error) result

val validate_fixture : ?filename:string -> fixture -> (unit, error) result

type source_row = {
  occurrence : Z.t;
  raw : Cabol_kernel.Types.Pub_key_hash.t;
  encoded : string;
  span : Syntax.span;
  admitted_row_id : string option;
  duplicate_of : string option;
}

type t = {
  fixture : fixture;
  filename : string;
  source : string;
  bounds : Planner.finite_bound list;
  required_rows : source_row list;
  actual_rows : source_row list;
  analysis : Cardano_relations.t;
  reference : Reference_executor.t;
  reference_count : Z.t;
  reference_accepted : bool;
}

(** Candidate plans are intentionally forgeable records.  [validate] rebuilds
    the complete authoritative plan and compares all of this pure data. *)
type candidate = t

val encode_source_atom :
  ?filename:string -> Cabol_kernel.Types.Pub_key_hash.t -> (string, error) result

val decode_source_atom :
  ?filename:string -> string -> (Cabol_kernel.Types.Pub_key_hash.t, error) result

val source_encoding_note : string

val canonical_source : fixture -> (string, error) result
val explain : t -> string

val build :
  ?filename:string -> fixture -> (candidate, error) result

val plan : ?filename:string -> fixture -> (candidate, error) result
val validate_candidate : fixture:fixture -> candidate -> (unit, error) result

val validate : fixture:fixture -> candidate -> (unit, error) result

val string_of_error : error -> string
val format_error : error -> string
