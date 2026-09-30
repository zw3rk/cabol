(** Lane R: backend exec-IR emitter (`contract.midnight-exec.json`).

    Execution-facing IR for Lane E's generic JS executor. Schema: [SCHEMA.md]
    in the Lane R dossier. *)

val to_yojson_from_wire_program :
  ?source_wire_program:string ->
  Yojson.Safe.t ->
  Midnight_ir.t ->
  Yojson.Safe.t
(** Project exec-IR from an already-rendered wire-program JSON value. *)

val to_yojson : ?source_wire_program:string -> Midnight_ir.t -> Yojson.Safe.t
(** Render exec-IR JSON for a lowered program (runs the wire-program stage). *)

val render : ?source_wire_program:string -> Midnight_ir.t -> string
(** Pretty-printed exec-IR artifact text with trailing newline. *)
