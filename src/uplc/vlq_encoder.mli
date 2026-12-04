(** Base64 VLQ encoding for source maps
    
    This module implements Variable Length Quantity encoding using base64,
    as specified in the Source Map v3 specification.
*)

(** Encode a single integer to base64 VLQ format *)
val encode_vlq : int -> string

(** Encode a list of integers to a base64 VLQ string *)
val encode_vlq_list : int list -> string

(** Encode a mapping segment (1, 4, or 5 integers) *)
val encode_segment : int list -> string

(** Encode multiple segments separated by commas *)
val encode_line : int list list -> string

(** Encode multiple lines separated by semicolons *)
val encode_mappings : int list list list -> string