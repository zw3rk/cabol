(** MZK-O (S6 §2): inventory of remaining lowerer/emitter shapes that can
    reach a fallback or silent generic path in official emission. *)

type behavior =
  | Silent_fallback of string
  | Defensive_branch of string

type action =
  | Implement_now
  | V1_reject
  | Defer_named
  | Replace_named
  | Prove_unreachable
  | Implemented

type entry = {
  id : string;
  family : string;
  construct : string;
  arises_in : string;
  behavior : behavior;
  action : action;
  code_or_token : string;
  evidence : string;
}

val entries : entry list
val actions : (string * action) list
val find : string -> entry option
