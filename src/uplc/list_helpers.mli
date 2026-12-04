(** Helper functions for list operations in UPLC *)

open Uplc_ast

(** Generate UPLC code for checking if an element is in a list *)
val generate_list_contains : term -> term -> term

(** Generate UPLC code for getting the nth element of a list (0-indexed) *)
val generate_list_nth : term -> term -> term

(** Generate UPLC code for calculating list length *)
val generate_list_length : term -> term