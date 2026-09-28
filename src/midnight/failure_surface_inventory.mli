(** MZK-N (S6 §1): machine failure surface inventory. *)

type surface =
  | Compile
  | Input_adapter
  | Proof_setup
  | Proof_generation
  | Verifier_reject
  | Emitter_unsupported
  | External_tool
  | Stale_artifact
  | Comparison

type status = Covered | Pin_added | Gap

type entry = {
  id : string;
  surface : surface;
  failure : string;
  codes : string list;
  json_path : string;
  status : status;
  pin : string option;
  gap_owner : string option;
  evidence : string;
}

val entries : entry list
val surfaces : surface list
val surface_name : surface -> string
val find : string -> entry option
val in_acl_gaps : entry list
val pin_added_without_pin : entry list
