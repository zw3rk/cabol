val source_ref : root:string -> path:string -> Wire.source_ref
(* Raises [Invalid_argument] when the source cannot be anchored to a git blob
   (git hash-object failed) — DEF-G-07: no [untracked:…] fallback, the
   decoders require a 40-hex git_oid. *)
val parse : root:string -> string list -> (Wire.source_ref list,string) result
