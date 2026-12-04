(** MZK-R (S7): full-support release gate readiness inventory. *)

type status = Green | Blocked | Controller

type slice = {
  id : string;
  title : string;
  status : status;
  evidence : string;
}

type gate = {
  id : string;
  title : string;
  status : status;
  blocker : string option;
  owner : string option;
  evidence : string;
}

type state_datum = {
  key : string;
  values : string list;
}

val status_name : status -> string
val slices : slice list
val gates : gate list
val state_data : state_datum list
val find_slice : string -> slice option
val find_gate : string -> gate option
val find_datum : string -> state_datum option
val slices_missing_evidence : slice list
val gates_missing_evidence : gate list
val blocked_without_owner : gate list
val controller_without_owner : gate list
