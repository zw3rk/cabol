(** Types for REDEFINES handling *)

(** Lane 36 round 8 (controller decision N2): the alias's/leaf's own
    OCCURS fact, taken from the same description whose
    offset/length/picture the walks record — the own-alias map
    ([Redefines_utils.build_redefines_map]) and the group-leaf walk
    ([Redefines_utils.build_group_redefines_map]). Lane-36 checks
    (CBL-68 scalar-ness) read these two fields; no code-generation
    path reads them. *)
type redefines_info = {
  base_field : string;
  base_pic : string option;
  redef_pic : string option;
  offset : int;  (* Position within the base field *)
  length : int;  (* Length of the redefining field *)
  redef_occurs : int option;
      (* The alias's/leaf's own OCCURS repetition count ([None] when
         its declaration carries no OCCURS clause). *)
  redef_occurs_dynamic : bool;
      (* The alias's/leaf's own OCCURS DYNAMIC flag. *)
}