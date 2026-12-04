(** Script-purpose spellings in one place (provisional). *)

open Ast

val word : script_purpose -> string
(** [SPENDING], [MINTING], ... — paragraph and TAG word. *)

val title_word : script_purpose -> string
(** [Spending], [Minting], ... — diagnostic convention. *)

val any_word : string
(** [ANY]. *)

val all_purposes : script_purpose list

val word_of_string : string -> script_purpose option
(** Case-insensitive. *)

val tag_number : script_purpose -> int
(** Plutus V3 ScriptInfo constructor tag. *)

val purpose_of_tag : int -> script_purpose option

val blueprint_name : script_purpose -> string
(** CIP-57 purpose enum value ([spend], [mint], ...). *)

val blueprint_any_suffix : string
(** Title suffix for R1/R2 validators ([any]). *)

val all_blueprint_names : string list
