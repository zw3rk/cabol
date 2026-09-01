(** Private compile-stage probe for the one-owned-source route law.

    Capture is off by default: {!emit} is a no-op unless a caller wraps work
    in {!with_capture}. Nested capture is rejected. This module must not be
    re-exported from {!Cabol_karda}. *)

type event =
  | Canonical_parse
  | Vector_parse
  | Check
  | Lower_fc01
  | Lower_fc03
  | Lower_fc05
  | Lower_family

let string_of_event = function
  | Canonical_parse -> "Canonical_parse"
  | Vector_parse -> "Vector_parse"
  | Check -> "Check"
  | Lower_fc01 -> "Lower_fc01"
  | Lower_fc03 -> "Lower_fc03"
  | Lower_fc05 -> "Lower_fc05"
  | Lower_family -> "Lower_family"

let string_of_events events =
  String.concat " " (List.map string_of_event events)

(** [None] = inactive (emit is a no-op). [Some cell] = capturing into [cell]. *)
let active_capture : event list ref option ref = ref None

let emit event =
  match !active_capture with
  | None -> ()
  | Some cell -> cell := event :: !cell

let with_capture (f : unit -> 'a) : event list * 'a =
  match !active_capture with
  | Some _ ->
      failwith
        "Compile_stage_probe.with_capture: nested capture is rejected"
  | None ->
      let cell = ref [] in
      active_capture := Some cell;
      Fun.protect
        ~finally:(fun () -> active_capture := None)
        (fun () ->
          let value = f () in
          (List.rev !cell, value))
