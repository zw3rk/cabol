(** Private sidecars from the same public compile/reference evaluation calls. *)
type t
val start : repo_root:string -> destination:string -> policy_preview:string option -> t
val record : t -> source_path:string -> language:string -> policy:string ->
  source:string -> policy_bytes:string -> Cabol_backend.Backend_artifacts.t ->
  (string -> string -> Cabol_uplc.Uplc_ast.data -> Cabol_backend.Eval_reference.t -> unit)
val verify_inputs : t -> unit
val finish : t -> vectors:(string * Cabol_uplc.Uplc_ast.data) list -> evidence:string -> unit
val abort : t -> unit
val policy_bytes : repo_root:string -> preview:string option -> relative:string -> string

module For_test : sig
  val validate_generic : vectors:(string * Cabol_uplc.Uplc_ast.data) list -> observations:Yojson.Safe.t list -> unit
end
