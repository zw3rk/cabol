(** Private compile-stage probe for the one-owned-source route law.

    Capture is off by default: {!emit} is a no-op unless a caller wraps work
    in {!with_capture}. Nested capture is rejected. The capture cell is
    private to this module (M37): callers can only scope a capture and read
    back the events, never poke the process-global state directly. This
    module must not be re-exported from {!Cabol_karda}. *)

type event =
  | Canonical_parse
  | Vector_parse
  | Check
  | Lower_fc01
  | Lower_fc03
  | Lower_fc05
  | Lower_family

val string_of_event : event -> string
val string_of_events : event list -> string

val emit : event -> unit
(** Record an event when a capture is active; no-op otherwise. *)

val with_capture : (unit -> 'a) -> event list * 'a
(** [with_capture f] runs [f] while recording every {!emit} into a fresh
    cell, returning the events in order with [f]'s result. Nested captures
    are rejected with a [Failure]. *)
