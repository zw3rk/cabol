(** MZK-P (S6 §3): generated-property-replay broadening gap inventory. *)

type bullet =
  | Abi_values
  | Map_read_modify
  | Standalone_replay
  | Shrink

type classification = Shipped | Implementable | Needs_property

type entry = {
  id : string;
  bullet : bullet;
  finding : string;
  shipped_evidence : string;
  classification : classification;
  pin : string option;
  prescription : string option;
}

val bullets : bullet list
val bullet_name : bullet -> string
val entries : entry list
val find : string -> entry option
val unclassified : bullet list
val shipped_without_pin : entry list
val needs_property_without_prescription : entry list
