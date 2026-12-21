(** Shared "did you mean" suggestion helper (Wave P0).

    Extracted and generalized from the CABOL parser's private
    Levenshtein typo finder so every frontend in the family shares
    one browser-pure implementation (no [unix]/[yojson]). *)

val levenshtein : string -> string -> int
(** Classic Levenshtein edit distance. *)

val did_you_mean :
  ?case_insensitive:bool ->
  ?max_dist:int ->
  string ->
  string list ->
  string option
(** The closest candidate within [max_dist] edits (default 2), or
    [None]. An exact match is skipped: suggesting the name the user
    already wrote is useless (structural parse failures must not get
    "did you mean <itself>?"). With [~case_insensitive:true] the
    distance is computed on lowercased copies but the candidate is
    returned in its original spelling. Ties keep the earliest
    candidate in list order. *)

val format_unknown :
  ?case_insensitive:bool ->
  ?max_dist:int ->
  ?max_candidates:int ->
  kind:string ->
  name:string ->
  string list ->
  string * string option
(** [(message, help)] for an unknown-name diagnostic:
    [message] is ["unknown <kind> '<name>'"], extended with
    ["; did you mean '<best>'?"] when a close candidate exists;
    [help] is ["Available: a, b, c"] over a cleaned, deduplicated
    candidate list capped at [max_candidates] (default 8, with a
    trailing ["... (N more)"] count), or [None] when there are no
    candidates. Feed both into [Diagnostic.error ~message ~help]. *)
